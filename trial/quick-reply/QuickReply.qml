import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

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
  readonly property var chat: { revision; return chats[current] || null }
  readonly property int waiting: {
    revision
    return Object.keys(chats).filter(function(id) { return id !== current && chats[id].unread > 0 }).length
  }

  function heading(c) { return c.name + " · " + c.platform }

  function incoming(id) {
    var c = chats[id]
    if (!c) return "no such chat"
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
      "--exec", "quickshell", "ipc", "-p", Quickshell.shellDir, "call", "quick-reply", "open", id]) }).running = true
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

  function open(id) {
    var c = chats[id]
    if (!c) return "no such chat"
    if (current && current !== id) chats[current].draft = field.text
    if (c.unread > 0) Quickshell.execDetached(["omarchy-notification-dismiss", heading(c)])
    c.unread = 0
    c.card = 0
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
    function state(): string {
      return JSON.stringify({ current: root.current, focus: field.activeFocus, text: field.text, waiting: root.waiting, sentTo: root.sentTo,
        last: Object.keys(root.chats).map(function(id) { var m = root.chats[id].messages; return id + ":" + (m.length ? (m[m.length - 1].mine ? "me:" : "") + m[m.length - 1].text : "") }) })
    }
  }

  PanelWindow {
    id: win
    // The monitor you work on, kept while it is open.
    property string monitor: ""
    screen: Quickshell.screens.find(function(s) { return s.name === win.monitor }) || Quickshell.screens[0]
    Connections {
      target: root
      function onCurrentChanged() {
        if (root.current && !win.visible && Hyprland.focusedMonitor) win.monitor = Hyprland.focusedMonitor.name
      }
    }
    visible: root.current !== "" || root.sentTo !== ""
    color: "transparent"
    anchors { top: true; right: true }
    // Where the cards hang.
    margins { top: Style.bar.sizeHorizontal + Style.gapsOut; right: Style.gapsOut }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "omarchy-quick-reply"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.current !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    implicitWidth: Style.space(380)
    // "Sent" covers a waiting card whole, rather than cutting through it.
    implicitHeight: Math.max(Style.space(68), content.height + Style.space(10) * 2 + plate.borderTop + plate.borderBottom)

    BorderSurface {
      id: plate
      anchors.fill: parent
      radius: Style.cornerRadius
      color: Commons.Color.notifications.background
      borderSpec: Border.surfaceSpec("notifications", "border", Commons.Color.notifications.border, Math.max(1, Style.space(2)))
    }

    Column {
      id: content
      x: Style.space(12) + plate.borderLeft
      y: root.chat ? Style.space(10) + plate.borderTop : (parent.height - height) / 2
      width: parent.width - x - Style.space(12) - plate.borderRight
      spacing: Style.space(8)

      readonly property color dim: Qt.darker(Commons.Color.notifications.text, 1.4)

      Text {
        visible: root.sentTo !== ""
        text: "󰄬  Sent to " + root.sentTo
        textFormat: Text.PlainText
        color: Commons.Color.notifications.text
        font { family: root.textFamily; pixelSize: Style.font.title }
      }

      Row {
        visible: root.chat !== null
        spacing: Style.space(10)
        Image {
          width: Style.space(28); height: width
          source: root.current ? "faces/" + root.current + ".png" : ""
          sourceSize { width: 128; height: 128 }
          smooth: true; mipmap: true
        }
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: root.chat ? root.heading(root.chat) : ""
          textFormat: Text.PlainText
          color: Commons.Color.notifications.text
          font { family: root.textFamily; pixelSize: Style.font.title; weight: Font.DemiBold }
        }
      }

      Repeater {
        model: root.chat ? root.chat.messages.slice(-3) : []
        Text {
          required property var modelData
          width: content.width
          text: (modelData.mine ? "You: " : "") + modelData.text
          textFormat: Text.PlainText
          wrapMode: Text.Wrap
          maximumLineCount: 4; elide: Text.ElideRight
          color: modelData.mine ? content.dim : Commons.Color.notifications.text
          font { family: root.textFamily; pixelSize: Style.font.title }
        }
      }

      Controls.TextArea {
        id: field
        visible: root.chat !== null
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
          if (enter && !(event.modifiers & Qt.ShiftModifier)) root.send()
          else if (event.key === Qt.Key_Escape) root.close()
          else if (event.key === Qt.Key_Tab) root.next()
          else return
          event.accepted = true
        }
      }

      Text {
        visible: root.chat !== null
        text: "Enter send" + (root.waiting ? "   Tab next (" + root.waiting + ")" : "") + "   Esc close"
        textFormat: Text.PlainText
        color: content.dim
        font { family: Style.font.family; pixelSize: Style.font.caption }
      }
    }
  }
}
