import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "SendKey.js" as SendKey

// A message shows as an ordinary Omarchy card whose one action opens this
// field, so Super + , replies. It never opens by itself: what you are typing
// elsewhere must not end up in a chat.
Scope {
  id: root

  property var chats: ({
    maya: { name: "Maya", platform: "Signal", unread: 0, at: 0, card: 0, draft: "", messages: [], next: 0,
      lines: ["Bring the green tent! 🏕️", "Perfect. Platform 3, don't be late", "And the coffee, please ☕", "You are the best"] },
    tom: { name: "Tom", platform: "WhatsApp", unread: 0, at: 0, card: 0, draft: "", messages: [], next: 0,
      lines: ["Got the tickets 🎟️ Are you in?", "Great, doors open at eight", "I'll save you a seat"] },
    priya: { name: "Priya", platform: "Telegram", unread: 0, at: 0, card: 0, draft: "", messages: [], next: 0,
      lines: ["Did you see the photos from Sunday?", "The one with the duck 😂", "Sending the rest tonight"] }
  })
  property int revision: 0
  readonly property string textFamily: "Liberation Sans"   // as in the cards
  property string current: ""   // the chat being answered
  property string sentTo: ""    // shown for a moment after sending
  property string monitor: ""   // where it opened
  property var fields: ({})     // monitor name -> its text field
  readonly property var field: fields[monitor] || { text: "", length: 0, activeFocus: false, forceActiveFocus: function() {} }
  property real asked: 0        // when the card was acted on, to measure the wait
  property real waited: 0

  // Set in the bar plugin's panel: Beeper's own send key, or yours.
  readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
  readonly property WatchedFile shellConfig: WatchedFile { path: root.config + "/omarchy/shell.json" }
  readonly property WatchedFile beeperConfig: WatchedFile { path: root.config + "/BeeperTexts/config.json" }
  readonly property var settings: SendKey.entry(SendKey.parse(shellConfig.text)) || {}
  // Off unless switched on there: no cards, and nothing to reply to.
  readonly property bool enabled: settings.messageNotifications === true
  onEnabledChanged: {
    if (enabled) return
    close()
    for (var id in chats) if (chats[id].unread > 0) read(id)
    revision++
  }
  function read(id) {
    Quickshell.execDetached(["omarchy-notification-dismiss", heading(chats[id])])
    chats[id].unread = 0
    chats[id].card = 0
  }
  readonly property var sendKeys: SendKey.choose(settings, beeperConfig.text)

  readonly property var chat: { revision; return chats[current] || null }
  readonly property int waiting: {
    revision
    return Object.keys(chats).filter(function(id) { return id !== current && chats[id].unread > 0 }).length
  }

  // What the card said: everything since your last reply, or that reply.
  function body(c) {
    var out = []
    for (var i = c.messages.length - 1; i >= 0 && !c.messages[i].mine && out.length < 4; i--) out.unshift(c.messages[i].text)
    return out.length || !c.messages.length ? out.join("\n") : "You: " + c.messages[c.messages.length - 1].text
  }
  function heading(c) { return c.name + " · " + c.platform }

  function incoming(id) {
    var c = chats[id]
    if (!c) return "no such chat"
    if (!enabled) return "off"
    c.messages = c.messages.concat([{ mine: false, text: c.lines[c.next % c.lines.length] }])
    c.next++
    c.at = Date.now()
    if (id !== current) { c.unread++; showCard(id) }
    revision++
    return "ok"
  }

  function showCard(id) {
    var c = chats[id]
    var news = c.messages.slice(-c.unread).map(function(m) { return m.text }).join("\n")
    var args = ["omarchy-notification-send", "--app-name", "Beeper trial", "-u", "normal", "-t", "20000", "-p", "--transient",
                "--image", Quickshell.shellDir + "/faces/" + id + ".png"]
    if (c.card) args.push("-r", String(c.card))
    sender.createObject(root, { chatId: id, command: args.concat([heading(c), news,
      "--exec", "bash", "-c", "echo \"$1 $EPOCHREALTIME\" 1<>\"$2\"", "reply", id, Quickshell.shellDir + "/open"]) }).running = true
  }

  Component {
    id: sender
    Process {
      id: proc
      property string chatId
      stdout: StdioCollector { onStreamFinished: root.chats[proc.chatId].card = parseInt(text) || 0 }
      onExited: destroy()
    }
  }

  // A line in a pipe: starting a Quickshell client for each card took 50 ms.
  Process {
    running: true
    command: ["bash", "-c", "exec cat <>\"$1\"", "reply", Quickshell.shellDir + "/open"]
    stdout: SplitParser {
      onRead: function(line) {
        var words = line.split(" ")
        root.asked = parseFloat(words[1]) * 1000 || 0
        console.log("HEARD " + Math.round(Date.now() - root.asked) + " ms")
        root.open(words[0])
      }
    }
  }

  function open(id) {
    var c = chats[id]
    if (!c) return "no such chat"
    if (!enabled) return "off"
    if (!current) monitor = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : Quickshell.screens[0].name
    if (current && current !== id) chats[current].draft = field.text
    if (c.unread > 0) read(id)
    sentTo = ""
    current = id
    revision++
    field.text = c.draft
    field.cursorPosition = field.length
    field.forceActiveFocus()
    return "ok"
  }

  function newest(unreadOnly) {
    var best = ""
    for (var id in chats)
      if (id !== current && chats[id].at > 0 && (!unreadOnly || chats[id].unread > 0) && (!best || chats[id].at > chats[best].at)) best = id
    return best
  }

  function next() { var id = newest(true); if (id) open(id) }

  function close() {
    if (current) chats[current].draft = field.text
    current = ""
  }

  // Go on in Beeper, in this chat. What you typed stays here as a draft: in a
  // link, other programs could read it.
  function openInBeeper() {
    var c = chats[current]
    if (!c) return
    close()
    Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/beeper-omarchy", "open"].concat(c.link ? [c.link] : []))
  }

  function send() {
    var words = field.text.trim(), id = current
    if (!words || !id) return
    var c = chats[id]
    c.messages = c.messages.concat([{ mine: true, text: words }])
    c.draft = ""
    field.text = ""
    sentTo = c.name
    current = ""
    revision++
    flash.restart()
    later(id, 6000)
  }

  function later(id, ms) { delayed.createObject(root, { chatId: id, interval: ms }).start() }
  Component {
    id: delayed
    Timer { property string chatId; onTriggered: { root.incoming(chatId); destroy() } }
  }
  Timer { id: flash; interval: 1200; onTriggered: root.sentTo = "" }

  function begin() { later("maya", 3000); later("tom", 14000); later("priya", 25000) }
  Component.onCompleted: if (Quickshell.env("QUICK_REPLY_TEST") !== "1") begin()

  IpcHandler {
    target: "quick-reply"
    function ping(): string { return "ok" }
    function restart(): void { root.begin() }
    function message(id: string): string { return root.incoming(id || "maya") }
    function open(id: string): string { return root.open(id) }
    function latest(): string { var id = root.newest(true) || root.newest(false); return id ? root.open(id) : "none" }
    // The invented chats have no place in Beeper: lend one a real chat's link.
    function link(id: string, url: string): string {
      if (!root.chats[id]) return "no such chat"
      if (!/^beeper:\/\/select-thread\/[^\s]+$/.test(url)) return "not a chat link"
      root.chats[id].link = url
      return "ok"
    }
    function isEnabled(): bool { return root.enabled }
    function state(): string {
      return JSON.stringify({ current: root.current, focus: field.activeFocus, text: field.text, waited: root.waited, sendKeys: root.sendKeys, waiting: root.waiting, sentTo: root.sentTo,
        last: Object.keys(root.chats).map(function(id) { var m = root.chats[id].messages; return id + ":" + (m.length ? (m[m.length - 1].mine ? "me:" : "") + m[m.length - 1].text : "") }) })
    }
  }

  // One window per monitor, always there and empty: a window that has to appear
  // is faded in by the compositor, and that wait shows on every reply.
  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: win
      required property var modelData
      readonly property bool here: root.monitor === modelData.name
      readonly property bool answering: here && root.chat !== null
      readonly property bool showing: answering || (here && root.sentTo !== "")
      readonly property var hyprMonitor: Hyprland.monitorFor(modelData)
      screen: modelData
      // An overlay costs a fullscreen game its direct path to the screen.
      visible: showing || !(hyprMonitor && hyprMonitor.activeWorkspace && hyprMonitor.activeWorkspace.hasFullscreen)
      color: "transparent"
      anchors { top: true; right: true }
      // Where the cards hang.
      margins { top: Style.bar.sizeHorizontal + Style.gapsOut; right: Style.gapsOut }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omarchy-quick-reply"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: answering ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      implicitWidth: Style.space(380)
      implicitHeight: Style.space(420)
      mask: Region { item: win.showing ? plate : null }

      Component.onCompleted: { var f = Object.assign({}, root.fields); f[modelData.name] = field; root.fields = f }
      Component.onDestruction: { var f = Object.assign({}, root.fields); delete f[modelData.name]; root.fields = f }

      FrameAnimation {
        // The second frame: the first with the field in it is on screen.
        running: root.asked > 0 && win.answering
        property int frames: 0
        onRunningChanged: frames = 0
        onTriggered: if (++frames === 2) { root.waited = Math.round(Date.now() - root.asked); console.log("WAITED " + root.waited + " ms"); root.asked = 0 }
      }

      BorderSurface {
        id: plate
        visible: win.showing
        width: parent.width
        // "Sent" covers a waiting card whole, rather than cutting through it.
        height: win.answering ? content.y + content.height + Style.space(10) + borderBottom : Style.space(64)
        radius: Style.cornerRadius
        color: Commons.Color.notifications.background
        borderSpec: Border.surfaceSpec("notifications", "border", Commons.Color.notifications.border, Math.max(1, Style.space(2)))

        Text {
          visible: !win.answering
          x: content.x
          anchors.verticalCenter: parent.verticalCenter
          text: "󰄬  Sent to " + root.sentTo
          textFormat: Text.PlainText
          color: Commons.Color.notifications.text
          font { family: root.textFamily; pixelSize: Style.font.title }
        }

        Column {
          id: content
          visible: win.answering
          x: plate.contentLeftInset + Style.space(12)
          y: plate.contentTopInset + Style.space(10)
          width: plate.width - x - plate.contentRightInset - Style.space(12)
          spacing: Style.space(10)
          readonly property color dim: Qt.darker(Commons.Color.notifications.text, 1.4)

          // The card as it was, measure for measure (Omarchy's Toast.qml): only
          // the reply is new.
          Item {
            width: parent.width
            height: Math.max(face.height, words.y + words.height)
            // At rest a card shows two lines and centres on those.
            readonly property real resting: headline.height + words.spacing + Math.ceil(metrics.height) * Math.min(2, said.lineCount)
            FontMetrics { id: metrics; font: said.font }
            Text { id: closeMark; visible: false; text: "✕"; font.pixelSize: Math.round(Style.font.caption * 1.44) }
            Image {
              id: face
              width: Style.space(40); height: width
              y: Math.max(0, (parent.resting - height) / 2)
              source: root.current ? "faces/" + root.current + ".png" : ""
              sourceSize { width: face.width * Screen.devicePixelRatio; height: face.width * Screen.devicePixelRatio }
              fillMode: Image.PreserveAspectCrop
            }
            Column {
              id: words
              x: face.width + Style.space(12)
              y: Math.max(0, (face.height - parent.resting) / 2)
              width: parent.width - x
              spacing: Style.space(3)
              Item {
                id: headline
                width: parent.width
                // The card's line also holds its close mark, which is taller.
                height: Math.max(title.implicitHeight, closeMark.implicitHeight)
                Text {
                  id: title
                  width: parent.width
                  anchors.verticalCenter: parent.verticalCenter
                  text: root.chat ? root.heading(root.chat) : ""
                  textFormat: Text.PlainText
                  elide: Text.ElideRight
                  color: Commons.Color.notifications.text
                  font { family: root.textFamily; pixelSize: Style.font.title; bold: true }
                }
              }
              Text {
                id: said
                width: parent.width
                text: root.chat ? root.body(root.chat) : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 8; elide: Text.ElideRight
                color: Qt.darker(Commons.Color.notifications.text, 1.15)
                font { family: root.textFamily; pixelSize: Style.font.title }
              }
            }
          }

          Controls.TextArea {
            id: field
            visible: win.answering
            width: content.width
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            placeholderText: root.chat ? "Reply to " + root.chat.name : ""
            color: Commons.Color.notifications.text
            placeholderTextColor: content.dim
            selectionColor: Style.selectionFillFor(Commons.Color.foreground, Commons.Color.accent)
            selectedTextColor: color
            font { family: root.textFamily; pixelSize: Style.font.title }
            padding: Style.space(8)
            background: BorderSurface {
              radius: Style.cornerRadius
              color: Style.controlFill(true, false, Commons.Color.notifications.text, Commons.Color.accent)
              borderSpec: Border.controlSpec("focus", Commons.Color.notifications.text, Commons.Color.accent)
            }
            Keys.onPressed: function(event) {
              var enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter
              if (root.sendKeys.indexOf(SendKey.fromEvent(event)) >= 0) { if (!event.isAutoRepeat) root.send() }
              else if (enter) { remove(selectionStart, selectionEnd); insert(cursorPosition, "\n") }
              else if (SendKey.fromEvent(event) === SendKey.OPEN) { if (!event.isAutoRepeat) root.openInBeeper() }
              else if (event.key === Qt.Key_Escape) root.close()
              else if (event.key === Qt.Key_Tab) root.next()
              else return
              event.accepted = true
            }
          }

          Text {
            visible: win.answering
            width: parent.width
            elide: Text.ElideRight
            text: SendKey.label(root.sendKeys[0]).replace(/ /g, "") + " send   Ctrl+O open" + (root.waiting ? "   Tab next (" + root.waiting + ")" : "") + "   Esc close"
            textFormat: Text.PlainText
            color: content.dim
            font { family: Style.font.family; pixelSize: Style.font.caption }
          }
        }
      }
    }
  }
}
