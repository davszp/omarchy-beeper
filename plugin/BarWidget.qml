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
  moduleName: "io.github.davszp.beeper"
  ipcTarget: moduleName
  manageIpc: false

  readonly property string command: Quickshell.env("HOME") + "/.local/bin/beeper-omarchy"
  readonly property var trayItem: Model.find(SystemTray.items.values)
  readonly property bool running: trayItem !== null
  readonly property int unread: running ? Model.unread(trayItem.tooltipTitle) : 0

  // The bar lays widgets out by implicit size, and Panel has none of its own.
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Which key sends a quick reply.
  readonly property WatchedFile beeperConfig: WatchedFile {
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/BeeperTexts/config.json"
  }
  readonly property bool notifies: isOn("messageNotifications")
  readonly property int switchCount: Model.settings.length - (notifies ? 0 : 1)
  readonly property bool ownSendKey: notifies && !isOn("replyLikeBeeper")
  readonly property string sendKey: SendKey.label(SendKey.choose(settings, beeperConfig.text)[0])
  property bool recording: false
  property string recordingProblem: ""

  // The settings first, your own send key if you have one, then Open and Quit.
  onRowCountChanged: cursor = Math.min(cursor, rowCount - 1)
  readonly property int rowCount: switchCount + (ownSendKey ? 1 : 0) + 2
  property int cursor: -1

  function run(action) {
    close()
    Quickshell.execDetached([command, action])
  }

  function isOn(key) {
    var row = Model.settings.find(s => s.key === key)
    return row && row.off ? setting(key, false) === true : setting(key, true) !== false
  }

  // Saved in shell.json, which beeper-omarchy watches to update Beeper.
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
    else if (dx !== 0) { if (cursor >= last - 1) cursor = dx > 0 ? last : last - 1 }
    // Open and Quit share a line.
    else if (dy > 0) cursor = cursor >= last - 1 ? cursor : cursor + 1
    else cursor = cursor === last ? last - 2 : Math.max(0, cursor - 1)
  }

  function activateCursor() {
    if (cursor < 0) return
    if (cursor < switchCount) toggleSetting(Model.settings[cursor].key)
    else if (cursor === rowCount - 2) run("open")
    else if (cursor === rowCount - 1) { if (running) run("quit") }
    else recording = true
  }

  onOpenedChanged: { cursor = -1; recording = false }
  onRecordingChanged: recordingProblem = ""

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.toggle() }
    function toggleSetting(key: string): string {
      if (!Model.settings.some(s => s.key === key)) return "unknown setting"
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
    tooltipText: Model.tooltip(root.running, root.unread)
    onPressed: function (b) {
      if (b === Qt.LeftButton) root.run("open")
      else if (b === Qt.RightButton) root.toggle()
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

          PanelSectionHeader { text: Model.tooltip(root.running, root.unread) }

          Repeater {
            model: Model.settings

            Toggle {
              required property var modelData
              required property int index
              width: column.width
              visible: index < root.switchCount
              label: modelData.label
              description: root.describe(modelData)
              checked: root.isOn(modelData.key)
              hasCursor: root.cursor === index
              activeFocusOnTab: false
              onHovered: function (over) { if (over) root.cursor = index }
              onClicked: root.toggleSetting(modelData.key)
            }
          }

          Button {
            id: recorder
            visible: root.ownSendKey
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
            visible: root.setting("liveTheming", false) !== true
            width: parent.width
            text: "Look changes show when Beeper next starts"
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: Qt.darker(Commons.Color.foreground, 1.5)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          Row {
            width: parent.width
            spacing: Style.spacing.md

            Button {
              width: (parent.width - parent.spacing) / 2
              text: "Open"
              bordered: true
              hasCursor: root.cursor === root.rowCount - 2
              onHovered: function (over) { if (over) root.cursor = root.rowCount - 2 }
              onClicked: root.run("open")
            }

            Button {
              width: (parent.width - parent.spacing) / 2
              text: "Quit"
              bordered: true
              enabled: root.running
              opacity: enabled ? 1 : 0.4
              hasCursor: root.cursor === root.rowCount - 1
              onHovered: function (over) { if (over) root.cursor = root.rowCount - 1 }
              onClicked: root.run("quit")
            }
          }
        }
      }
    }
  }
}
