import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model
import "SendKey.js" as SendKey

// Beeper in the bar: left click opens it, right click opens the settings.
// Everything shown here comes from Beeper's own tray icon, which tells the
// shell about each change, so there is nothing to poll.
Panel {
  id: root
  moduleName: "io.github.davszp.omarchy-beeper"
  ipcTarget: moduleName
  manageIpc: false

  readonly property string command: Quickshell.env("HOME") + "/.local/bin/omarchy-beeper"
  readonly property var trayItem: Model.find(SystemTray.items.values)
  readonly property bool running: trayItem !== null
  readonly property int unread: running ? Model.unread(trayItem.tooltipTitle) : 0

  // The bar lays widgets out by implicit size, and Panel has none of its own.
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Set up by the install script, which only runs when asked to here.
  readonly property string folder: decodeURIComponent(String(Qt.resolvedUrl(".")).replace(/^file:\/\//, ""))
  readonly property WatchedFile marker: WatchedFile { path: Quickshell.env("HOME") + "/.local/state/omarchy-beeper/installed" }
  readonly property WatchedFile launcher: WatchedFile { path: "/usr/share/applications/beeper.desktop" }
  readonly property WatchedFile progress: WatchedFile {
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/omarchy-beeper.setup"
    onTextChanged: root.marker.reread()
  }
  readonly property bool ready: parseInt(marker.text) === Model.SETUP
  readonly property bool working: progress.text.trim() === "working" || (asked === "replyOn" && asking.text.trim() === "working")
  // Quick reply's access to Beeper, which bin/omarchy-beeper-reply asks for.
  readonly property WatchedFile access: WatchedFile { path: Quickshell.env("HOME") + "/.local/state/omarchy-beeper/connected" }
  readonly property WatchedFile asking: WatchedFile {
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/omarchy-beeper.access"
    onTextChanged: { root.access.reread(); if (text.trim() === "done" && root.asked === "replyOn") root.asked = "" }
  }
  readonly property string replyFailure: /^failed: /.test(asking.text) ? asking.text.trim().slice(8) : ""
  readonly property string failure: /^failed: /.test(progress.text) ? progress.text.trim().slice(8) : ""

  // "" is the settings; the others ask something, see Model.page.
  property string asked: ""
  readonly property string pageName: ready ? asked : launcher.text ? "setup" : "missing"
  readonly property var page: Model.page(pageName, running, /^(0|)$/.test(tracing.text.trim()))
  readonly property var buttons: page ? page.buttons : [["Open", "open"], ["Quit", "quit"], ["Uninstall", "askUninstall"]]
  // An update may ask for the setup again: then the choice made before counts.
  property bool liveChoice: isOn("liveTheming")
  property WatchedFile tracing: WatchedFile { path: "/proc/sys/kernel/yama/ptrace_scope" }
  onPageNameChanged: cursor = -1

  function act(name) {
    if (working) return
    if (name === "open" || (name === "quit" && running)) run(name)
    else if (name === "askUninstall") asked = "uninstall"
    else if (name === "settings") asked = ""
    else if (name === "close") close()
    else if (name === "setup") {
      save("liveTheming", liveChoice)
      Quickshell.execDetached(["bash", folder + "install", "--panel"])
    } else if (name === "liveOn" || name === "liveOff") {
      save("liveTheming", name === "liveOn")
      asked = ""
      if (running) Quickshell.execDetached([command, "restart"])
    } else if (name === "replyOn") {
      // Counts once Beeper has allowed it, see isOn.
      save("messageNotifications", true)
      Quickshell.execDetached([folder + "bin/omarchy-beeper-reply", "connect"])
    } else if (name === "uninstall") {
      close()
      Quickshell.execDetached(["bash", folder + "install", "--uninstall"])
    }
  }

  // Which key sends a quick reply.
  readonly property WatchedFile beeperConfig: WatchedFile {
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/BeeperTexts/config.json"
  }
  readonly property bool notifies: isOn("messageNotifications")
  readonly property int switchCount: Model.settings.length - (notifies ? 0 : 2)
  readonly property bool ownSendKey: notifies && !isOn("replyLikeBeeper")
  readonly property string sendKey: SendKey.label(SendKey.choose(settings, beeperConfig.text)[0])
  property bool recording: false
  property string recordingProblem: ""

  // The switches first, your own send key if you have one, then the buttons,
  // which share a line. The setup has one switch.
  onRowCountChanged: cursor = Math.min(cursor, rowCount - 1)
  readonly property int rowCount: firstButton + buttons.length
  readonly property int firstButton: pageName === "setup" ? 1 : page ? 0 : switchCount + (ownSendKey ? 1 : 0)
  property int cursor: -1

  function run(action) {
    close()
    Quickshell.execDetached([command, action])
  }

  function isOn(key) {
    if (key === "messageNotifications" && access.text.trim() !== "yes") return false
    var row = Model.settings.find(s => s.key === key)
    return row && row.off ? setting(key, false) === true : setting(key, true) !== false
  }

  // Saved in shell.json, which omarchy-beeper watches to update Beeper.
  function toggleSetting(key) { return save(key, !isOn(key)) }

  function save(key, value) {
    var next = JSON.parse(JSON.stringify(settings || {}))
    next[key] = value
    return bar && bar.shell ? bar.shell.updateEntryInline(moduleName, next) : false
  }

  function record(key) {
    recordingProblem = SendKey.problem(key)
    if (!recordingProblem) save("replySendKey", key)
    return !recordingProblem
  }

  function describe(row) {
    if (row.key !== "replyLikeBeeper") return row.description
    return ownSendKey ? "Off: with your own key" : "Beeper sends with " + sendKey
  }

  function moveCursor(dx, dy) {
    var last = rowCount - 1
    if (cursor < 0) cursor = 0
    else if (dx !== 0) { if (cursor >= firstButton) cursor = Math.max(firstButton, Math.min(last, cursor + dx)) }
    else if (dy > 0) cursor = cursor >= firstButton ? cursor : cursor + 1
    else cursor = Math.max(0, Math.min(cursor, firstButton) - 1)
  }

  function activateCursor() {
    if (cursor < 0) return
    if (cursor >= firstButton) act(buttons[cursor - firstButton][1])
    else if (page) liveChoice = !liveChoice
    else if (cursor < switchCount) flip(Model.settings[cursor].key)
    else recording = true
  }

  // What gives control over Beeper is explained first.
  function flip(key) {
    if (key === "messageNotifications") {
      if (!isOn(key)) { asked = "replyOn"; return }
      toggleSetting(key)
      Quickshell.execDetached([folder + "bin/omarchy-beeper-reply", "disconnect"])
    } else if (key === "liveTheming") asked = isOn(key) ? "liveOff" : "liveOn"
    else toggleSetting(key)
  }

  onOpenedChanged: { cursor = -1; recording = false; asked = ""; marker.reread(); progress.reread(); launcher.reread(); access.reread() }
  onRecordingChanged: recordingProblem = ""

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.toggle() }
    function reminded(): void { root.save("reminded", true) }
    function toggleSetting(key: string): string {
      if (!Model.settings.some(s => s.key === key)) return "unknown setting"
      if (key === "liveTheming" || key === "messageNotifications") return "ask in the panel"
      return root.toggleSetting(key) ? "saved" : "not saved"
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.setting("icon", String.fromCodePoint(0xF0361))
    fontSize: Style.font.icon
    dimmed: !root.running
    tooltipText: root.ready ? Model.tooltip(root.running, root.unread) : "Beeper: click to set up"
    onPressed: function (b) {
      if (b === Qt.LeftButton && root.ready) root.run("open")
      else if (b === Qt.LeftButton || b === Qt.RightButton) root.toggle()
    }

    Rectangle {
      objectName: "unreadDot"
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.rightMargin: Style.space(3)
      anchors.topMargin: Style.space(4)
      width: Style.space(5)
      height: width
      radius: width / 2
      visible: root.unread > 0 && root.isOn("showUnreadDot")
      color: Commons.Color.accent
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    bar: root.bar
    owner: root
    open: root.opened
    focusTarget: loadedContent
    contentWidth: fittedContentWidth(Style.space(340))
    contentHeight: fittedContentHeight(loadedContentHeight)

    content: Component {
      PanelKeyCatcher {
        anchors.fill: parent
        id: catcher
        implicitHeight: column.implicitHeight
        blocked: root.recording
        onMoveRequested: function (dx, dy) { root.moveCursor(dx, dy) }
        onTabRequested: function (direction) {
          root.cursor = root.cursor < 0 ? 0 : (root.cursor + direction + root.rowCount) % root.rowCount
        }
        onActivateRequested: root.activateCursor()
        onCloseRequested: root.close()

        Column {
          id: column
          width: parent.width
          spacing: Style.spacing.md

          PanelSectionHeader { text: root.page ? root.page.title : Model.tooltip(root.running, root.unread) }

          Text {
            visible: root.page !== null
            width: parent.width
            text: root.page ? root.page.text : ""
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: Commons.Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          Toggle {
            visible: root.pageName === "setup"
            width: column.width
            label: "Live theming"
            description: "Change the look while Beeper runs"
            checked: root.liveChoice
            hasCursor: root.cursor === 0
            activeFocusOnTab: false
            onHovered: function (over) { if (over) root.cursor = 0 }
            onClicked: root.liveChoice = !root.liveChoice
          }

          Text {
            visible: root.pageName === "setup"
            width: parent.width
            text: root.working ? "Setting up…" : root.failure ? "That did not work: " + root.failure : Model.LIVE
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.failure && !root.working ? Commons.Color.urgent : Qt.darker(Commons.Color.foreground, 1.5)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          Text {
            visible: root.pageName === "replyOn" && text !== ""
            width: parent.width
            text: root.working ? "Waiting for your answer in Beeper…" : root.replyFailure ? "That did not work: " + root.replyFailure : ""
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.replyFailure && !root.working ? Commons.Color.urgent : Qt.darker(Commons.Color.foreground, 1.5)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          Repeater {
            model: Model.settings

            Toggle {
              required property var modelData
              required property int index
              width: column.width
              visible: !root.page && index < root.switchCount
              label: modelData.label
              description: root.describe(modelData)
              checked: root.isOn(modelData.key)
              hasCursor: root.cursor === index
              activeFocusOnTab: false
              onHovered: function (over) { if (over) root.cursor = index }
              onClicked: root.flip(modelData.key)
            }
          }

          Button {
            id: recorder
            visible: root.ownSendKey && !root.page
            width: column.width
            bordered: true
            text: !root.recording ? "Send with " + root.sendKey + "  (change)"
                  : root.recordingProblem || "Press the new key, Esc cancels"
            hasCursor: root.cursor === root.switchCount
            onHovered: function (over) { if (over) root.cursor = root.switchCount }
            onClicked: root.recording = true

            // Done when the key is let go: a held Enter would start it again.
            Item {
              id: listener
              property bool done: false
              Connections {
                target: root
                function onRecordingChanged() {
                  listener.done = false
                  if (root.recording) listener.forceActiveFocus()
                  else catcher.forceActiveFocus()
                }
              }
              Keys.onPressed: function (event) {
                event.accepted = true
                if (event.isAutoRepeat || !root.recording) return
                var key = SendKey.fromEvent(event)
                if (event.key === Qt.Key_Escape) root.recording = false
                else if (key) done = root.record(key)
              }
              Keys.onReleased: function (event) {
                event.accepted = true
                if (done && !event.isAutoRepeat) root.recording = false
              }
            }
          }

          Text {
            visible: !root.page && !root.isOn("liveTheming")
            width: parent.width
            text: "Look changes show when Beeper next starts"
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: Qt.darker(Commons.Color.foreground, 1.5)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          Row {
            id: row
            width: parent.width
            spacing: Style.spacing.md

            Repeater {
              model: root.buttons

              Button {
                required property var modelData
                required property int index
                width: (row.width - row.spacing * (root.buttons.length - 1)) / root.buttons.length
                text: modelData[0]
                bordered: true
                enabled: !root.working && (modelData[1] !== "quit" || root.running)
                opacity: enabled ? 1 : 0.4
                hasCursor: root.cursor === root.firstButton + index
                onHovered: function (over) { if (over) root.cursor = root.firstButton + index }
                onClicked: root.act(modelData[1])
              }
            }
          }
        }
      }
    }
  }
}
