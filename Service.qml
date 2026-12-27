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

// Message cards and quick reply. A message shows as an ordinary Omarchy card
// whose one action opens this field, so Super + , replies. It never opens by
// itself: what you are typing elsewhere must not end up in a chat.
Scope {
  id: root

  // Filled by the helper: key -> { chat, name, platform, image, canReply,
  // messages, unread, at, card, busy, gone, next, onCard, last, saw, draft }. The keys are our own, and new ones after
  // a restart: a card from Omarchy's history must never open another chat.
  property var chats: ({})
  readonly property string session: Date.now().toString(36)
  property int lastKey: Math.floor(Date.now() / 1000) % 1e7
  property int revision: 0
  readonly property string textFamily: Style.font.family   // the Omarchy font; the cards have a fixed one
  property string current: ""   // the chat being answered
  // Whether the field has the keyboard. It lets go when the mouse leaves it, or
  // moves clearly away without having been in it. A bump does not count: the
  // rest of a reply would end up in another window.
  property bool held: true
  property bool inside: false
  property var mouseWas: null
  onHeldChanged: mouseWas = null
  function moved(x, y) {
    if (!mouseWas) mouseWas = [x, y]
    else if (!inside && Math.hypot(x - mouseWas[0], y - mouseWas[1]) > 60) held = false
  }
  // Windows only hear of the mouse above themselves, so Hyprland is asked.
  Process {
    running: root.chat !== null && root.held && !root.inside
    command: ["sh", "-c", "while hyprctl cursorpos; do sleep 0.1; done"]
    stdout: SplitParser {
      onRead: function(line) {
        var at = /^(-?\d+), (-?\d+)/.exec(line)
        if (at && root.chat && root.held) root.moved(Number(at[1]), Number(at[2]))
      }
    }
  }
  function hovered(now) {
    inside = now
    held = now
    if (!now || !chat) return
    field.forceActiveFocus()
    saw(chat)
  }
  property string notice: ""    // shown for a moment after sending
  property string noticeFor: "" // whose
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
  // Off unless switched on there and allowed in Beeper.
  readonly property string home: Quickshell.env("HOME")
  readonly property string folder: decodeURIComponent(String(Qt.resolvedUrl(".")).replace(/^file:\/\//, ""))
  readonly property WatchedFile access: WatchedFile { path: root.home + "/.local/state/omarchy-beeper/connected" }
  // Written while access is asked for. Its folder always exists, the other's not.
  readonly property WatchedFile asking: WatchedFile {
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/omarchy-beeper.access"
    onTextChanged: root.access.reread()
  }

  // Once after the plugin was added: nothing changes until the setup has run,
  // which looks as if it did not work. Kept in the plugin's own settings, so
  // that it goes with them.
  readonly property WatchedFile marker: WatchedFile { path: root.home + "/.local/state/omarchy-beeper/installed" }
  readonly property WatchedFile launcher: WatchedFile { path: "/usr/share/applications/beeper.desktop" }
  Timer {
    interval: 1500
    running: settings.id !== undefined && settings.reminded !== true && !marker.text && launcher.text !== ""
    onTriggered: {
      Quickshell.execDetached(["omarchy-notification-send", "-g", "󰍡", "-t", "20000", "Finish setting up Beeper",
        "Nothing has changed yet. Click here, or the Beeper icon in the bar.", "--exec", "omarchy-shell", SendKey.ID, "open"])
      Quickshell.execDetached(["omarchy-shell", SendKey.ID, "reminded"])
    }
  }

  readonly property bool enabled: settings.messageNotifications === true && access.text.trim() === "yes"
  onEnabledChanged: {
    helper.running = enabled
    if (enabled) return
    Quickshell.execDetached(["rm", "-f", pipe])
    notice = ""
    close()
    for (var id in chats) read(id)
    chats = {}
    revision++
  }
  function read(id) {
    var c = chats[id]
    c.unread = 0
    c.next = null
    if (c.busy) c.gone = true
    else if (c.card) dismiss(id)
    c.card = 0
  }
  // Omarchy takes cards down by a piece of their title, and "Ana" is also a
  // piece of "Joana". So each chat's title has a mark of its own, which is the
  // chat's number in characters that do not show.
  function mark(id) {
    return "\u2063" + parseInt(id.split("-")[1]).toString(2).replace(/0/g, "\u2061").replace(/1/g, "\u2062") + "\u2063"
  }
  function dismiss(id) { Quickshell.execDetached(["omarchy-notification-dismiss", mark(id)]) }
  readonly property var sendKeys: SendKey.choose(settings, beeperConfig.text)

  readonly property var chat: { revision; return chats[current] || null }
  readonly property int waiting: {
    revision
    return Object.keys(chats).filter(function(id) { return id !== current && chats[id].unread > 0 }).length
  }

  // Everything since your last reply, or that reply.
  function sinceReply(c) {
    var out = []
    for (var i = c.messages.length - 1; i >= 0 && !c.messages[i].mine; i--) out.unshift(c.messages[i].text)
    return out.length || !c.messages.length ? out : ["You: " + c.messages[c.messages.length - 1].text]
  }
  // Words, and web addresses to click. An address is always shown as it is, so
  // it cannot pretend to go elsewhere, and one that was cut off is not a link.
  function rich(text) {
    function safe(part) {
      return part.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/ (?= )/g, "&nbsp;").replace(/\n/g, "<br>")
    }
    var out = "", from = 0, match, web = /https?:\/\/[^\s<>"\u200b-\u200f\u2060]+/gi
    while ((match = web.exec(text))) {
      var url = match[0].replace(/[.,;:!?'*)\]]+$/, function(end) { return end[0] === ")" && match[0].indexOf("(") >= 0 ? ")" : "" })
      out += safe(text.slice(from, match.index)) + (/…$/.test(url) ? safe(url) : "<a href=\"" + url + "\">" + safe(url) + "</a>")
      from = web.lastIndex = match.index + url.length
    }
    return out + safe(text.slice(from))
  }
  function follow(url) {
    if (!/^https?:\/\//i.test(url)) return
    close()
    Quickshell.execDetached(["xdg-open", url])
  }
  property string shown: ""   // as much of that as fits the field
  readonly property int maxRows: 12
  // Beeper and the sender may know what you had in front of you.
  function saw(c) {
    if (!c.last || c.saw === c.last) return
    c.saw = c.last
    order({ "do": "saw", chat: c.chat, id: c.last })
  }
  function heading(c) { return words(c.name + (c.platform ? " · " + c.platform : "")) }
  function picture(c) { return c.image || "/usr/share/icons/hicolor/512x512/apps/beepertexts.png" }
  function keyOf(chat) {
    for (var id in chats) if (chats[id].chat === chat) return id
    return ""
  }

  // The connection to Beeper, a line of JSON per event and order. Replies go
  // down the pipe, where other programs cannot see them.
  Process {
    id: helper
    command: [root.folder + "bin/omarchy-beeper-reply", "run"]
    stdinEnabled: true
    stdout: SplitParser { onRead: function(line) { root.heard(JSON.parse(line)) } }
    stderr: SplitParser { onRead: function(line) { console.error(line) } }
    onExited: again.start()
  }
  Component.onCompleted: helper.running = enabled
  Timer { id: again; interval: 2000; onTriggered: helper.running = root.enabled }
  function order(what) { helper.write(JSON.stringify(what) + "\n") }

  function heard(event) {
    if (event.type === "message") return incoming(event)
    if (event.type === "sent") return answered(event)
    if (event.type === "recalled" || event.type === "lost") return recalled(event)
    var id = keyOf(event.chat)
    if (!id) return
    if (event.type === "read" && id !== current && chats[id].unread > 0) { read(id); revision++ }
    else if (event.type === "opened") chats[id].draft = ""
    else if (event.type === "undelivered") problem(id, "was not delivered", "Open the chat in Beeper to try again.")
  }

  readonly property bool inBeeper: {
    var top = ToplevelManager.activeToplevel
    return top !== null && /^beeper(texts)?$/i.test(top.appId)
  }

  // A card from before the bar last started, as in Omarchy's history. It names
  // its chat, so the helper can look that up again.
  property string recalling: ""
  function recall(chat) {
    if (!enabled || !chat) return recalled({ type: "lost", chat: "" })
    recalling = chat
    patience.restart()
    order({ "do": "recall", chat: chat })
  }
  function recalled(event) {
    if (event.chat !== recalling) return
    recalling = ""
    patience.stop()
    if (event.type === "lost") { asked = 0; Quickshell.execDetached([beeper, "open"]); return }
    var id = keyOf(event.chat)
    if (!id) {
      id = meet(event)
      chats[id].messages = event.messages
    }
    open(id)
  }
  Timer { id: patience; interval: 4000; onTriggered: root.recalled({ type: "lost", chat: root.recalling }) }

  function incoming(event) {
    if (!enabled) return
    var id = meet(event), c = chats[id]
    c.messages = c.messages.concat([{ mine: false, text: event.text }]).slice(-50)
    if (id === current && held) saw(c)
    // Whoever is in Beeper sees it there.
    if (id !== current && !inBeeper) { c.unread++; showCard(id) }
    revision++
  }
  function meet(event) {
    var id = keyOf(event.chat)
    if (!id) { id = session + "-" + (++lastKey); chats[id] = { chat: event.chat, messages: [], unread: 0, card: 0, busy: false, gone: false, next: null, onCard: "", last: "", saw: "", draft: "" } }
    var c = chats[id]
    c.name = event.name; c.platform = event.platform; c.image = event.image; c.canReply = event.canReply
    c.at = Date.now()
    c.last = event.id
    return id
  }

  // Omarchy's cards read a few tags in their text, and the command that shows
  // them reads options. A message is never more than words: an invisible
  // character keeps it from being either.
  function words(text) { return text.replace(/<(?=[\/a-z!])|&(?=#?\w+;)/gi, "$&\u2060").replace(/^-/, "\u2060-") }

  // One at a time per chat: the next one replaces it, and needs its number.
  function card(id, headline, text, extra) {
    chats[id].next = [headline, text, extra]
    if (!chats[id].busy) post(id)
  }
  function post(id) {
    var c = chats[id], headline = c.next[0], text = c.next[1], extra = c.next[2]
    c.next = null
    c.busy = true
    var args = ["omarchy-notification-send", "--app-name", "Beeper", "-t", "20000", "-p", "--image", picture(c)].concat(extra)
    if (settings.keepInHistory === false) args.push("--transient")
    if (c.card) args.push("-r", String(c.card))
    sender.createObject(root, { chatId: id, command: args.concat([headline, words(text),
      "--exec", "bash", "-c", "[[ -p $2 ]] && echo \"$1 $EPOCHREALTIME $4\" 1<>\"$2\" || exec \"$3\" open", "reply", id, pipe, beeper, encodeURIComponent(c.chat)]) }).running = true
  }
  function posted(id, number) {
    var c = chats[id]
    // Read, or switched off, while it was on its way.
    if ((!c || c.gone) && number) dismiss(id)
    if (!c) return
    c.card = c.gone ? 0 : number
    c.gone = c.busy = false
    if (c.next) post(id)
  }
  function showCard(id) {
    var c = chats[id]
    // A card shows two lines, from the top. So only the newest go on it: two
    // short messages, or one, and how many there are.
    var texts = sinceReply(c).slice(-c.unread), last = texts.slice(-2)
    if (last.some(function(text) { return text.length > 40 || text.indexOf("\n") >= 0 })) last = last.slice(-1)
    c.onCard = last.join("\n")
    card(id, heading(c) + mark(id) + (c.unread > last.length ? " · " + c.unread + " new" : ""), c.onCard, [])
  }
  function problem(id, what, why) { card(id, "Your reply to " + chats[id].name + mark(id) + " " + what, why, ["-u", "critical"]) }

  Component {
    id: sender
    Process {
      id: proc
      property string chatId
      stdout: StdioCollector { id: number }
      onExited: { root.posted(chatId, parseInt(number.text) || 0); destroy() }
    }
  }

  // A line in a pipe: starting a Quickshell client for each card took 50 ms.
  readonly property string beeper: home + "/.local/bin/omarchy-beeper"
  readonly property string pipe: Quickshell.env("XDG_RUNTIME_DIR") + "/omarchy-beeper.reply"
  Process {
    running: root.enabled
    command: ["bash", "-c", "rm -f \"$1\"; mkfifo -m 600 \"$1\" && exec cat <>\"$1\"", "reply", root.pipe]
    stdout: SplitParser {
      onRead: function(line) {
        var words = line.split(" ")
        root.asked = parseFloat(words[1]) * 1000 || 0
        var chat = decodeURIComponent(words[2] || "")
        if (!root.enabled || root.open(root.chats[words[0]] ? words[0] : root.keyOf(chat)) === "no such chat") root.recall(chat)
      }
    }
  }

  function open(id) {
    var c = chats[id]
    if (!enabled) return "off"
    if (!c) return "no such chat"
    if (!c.canReply) { read(id); revision++; return inBeeperNow(c) }
    if (!current) monitor = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : Quickshell.screens[0].name
    if (current) chats[current].draft = field.text   // also when it is this one
    if (c.unread > 0) read(id)
    notice = ""
    if (!current) round = [id]
    else if (round.indexOf(id) < 0) round = round.concat([id])
    if (!current) inside = false
    current = id
    held = true
    mouseWas = null
    revision++
    saw(c)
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

  // Tab and Shift + Tab go round the unread chats, newest first. Those already
  // looked at stay in the round until the field closes, so there is a way back.
  property var round: []
  function step(by) {
    var ids = round.filter(function(id) { return chats[id] })
    var more = Object.keys(chats).filter(function(id) { return ids.indexOf(id) < 0 && chats[id].unread > 0 && chats[id].canReply })
    round = ids.concat(more.sort(function(a, b) { return chats[b].at - chats[a].at }))
    var to = round[(round.indexOf(current) + by + round.length) % round.length]
    if (to !== current) open(to)
  }

  function close() {
    if (current) chats[current].draft = field.text
    current = ""
  }

  // Go on in Beeper, in this chat, with what you typed.
  function openInBeeper() {
    var c = chats[current]
    if (!c) return
    close()
    inBeeperNow(c)
  }
  function inBeeperNow(c) {
    // Shows the window at once; the chat follows.
    Quickshell.execDetached([beeper, "open"])
    order({ "do": "open", chat: c.chat, text: c.draft })
    return "opened in Beeper"
  }

  property int lastRef: 0
  property var sending: ({})   // ref -> { id, text }
  function send() {
    var text = field.text.trim(), id = current
    if (!text || !id) return
    var c = chats[id], ref = ++lastRef
    c.messages = c.messages.concat([{ mine: true, text: text }]).slice(-50)
    c.draft = ""
    field.text = ""
    current = ""
    revision++
    sending[ref] = { id: id, text: text }
    noticeFor = id
    notice = "󰔟  Sending to " + c.name
    order({ "do": "send", ref: ref, chat: c.chat, id: c.last, text: text })
  }
  // Beeper took it, or not: then it is back in the field.
  function answered(event) {
    var was = sending[event.ref]
    delete sending[event.ref]
    if (!was || !chats[was.id]) return
    var c = chats[was.id], shown = notice !== "" && noticeFor === was.id
    if (event.ok) {
      if (shown) { notice = "󰄬  Sent to " + c.name; flash.restart() }
      return
    }
    if (shown) notice = ""
    c.messages = c.messages.filter(function(m) { return !m.mine || m.text !== was.text })
    if (current === was.id) field.text = [was.text, field.text].filter(Boolean).join("\n")
    else c.draft = [was.text, c.draft].filter(Boolean).join("\n")
    revision++
    problem(was.id, "was not sent", event.error)
  }
  Timer { id: flash; interval: 1200; onTriggered: root.notice = "" }

  // For a shortcut of your own: omarchy-shell io.github.davszp.omarchy-beeper.reply latest
  IpcHandler {
    target: "io.github.davszp.omarchy-beeper.reply"
    function latest(): string { var id = root.newest(true) || root.newest(false); return id ? root.open(id) : "none" }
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
      readonly property bool showing: answering || (here && root.notice !== "")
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
      // The cards are in Overlay too, where the last to come is on top. So the
      // field waits a layer below, and comes when it opens.
      WlrLayershell.layer: showing ? WlrLayer.Overlay : WlrLayer.Top
      WlrLayershell.keyboardFocus: answering && root.held ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      implicitWidth: Style.space(380)
      implicitHeight: Style.space(600)
      mask: Region { item: win.showing ? plate : null }

      Component.onCompleted: { var f = Object.assign({}, root.fields); f[modelData.name] = field; root.fields = f }
      Component.onDestruction: { var f = Object.assign({}, root.fields); delete f[modelData.name]; root.fields = f }

      // The newest messages that fit, and how many came before them.
      function fit() {
        var c = root.chats[root.current]
        if (!here || !c) return
        var all = root.sinceReply(c), shown = ""
        for (var n = 1; n <= all.length; n++) {
          var text = (n < all.length ? "+" + (all.length - n) + " earlier\n" : "") + all.slice(-n).join("\n")
          probe.text = root.rich(text)
          if (n > 1 && probe.lineCount > root.maxRows) break
          shown = text
        }
        root.shown = shown
      }
      Connections { target: root; function onRevisionChanged() { win.fit() } }

      FrameAnimation {
        // The second frame: the first with the field in it is on screen.
        running: root.asked > 0 && win.answering
        property int frames: 0
        onRunningChanged: frames = 0
        onTriggered: if (++frames === 2) { root.waited = Math.round(Date.now() - root.asked); root.asked = 0 }
      }

      BorderSurface {
        id: plate
        visible: win.showing
        HoverHandler { enabled: win.answering; onHoveredChanged: if (win.answering) root.hovered(hovered) }
        opacity: win.answering && !root.held ? 0.75 : 1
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
          width: content.width
          elide: Text.ElideRight
          text: root.notice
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
            // At rest a card shows two lines and centres on those. The picture stays
            // where the card had it, so that is measured in the card's font.
            readonly property real resting: Math.max(cardTitle.implicitHeight, closeMark.implicitHeight) + words.spacing + Math.ceil(cardMetrics.height) * Math.min(2, cardSaid.lineCount)
            readonly property real textHeight: headline.height + words.spacing + Math.ceil(metrics.height) * Math.min(2, said.lineCount)
            FontMetrics { id: metrics; font: said.font }
            FontMetrics { id: cardMetrics; font: cardSaid.font }
            Text { id: cardTitle; visible: false; text: title.text; textFormat: Text.PlainText; font { family: "Liberation Sans"; pixelSize: Style.font.title; bold: true } }
            Text { id: cardSaid; visible: false; width: words.width; text: root.chat ? root.chat.onCard : ""; textFormat: Text.PlainText; wrapMode: Text.Wrap; font { family: "Liberation Sans"; pixelSize: Style.font.title } }
            Text { id: closeMark; visible: false; text: "✕"; font.pixelSize: Math.round(Style.font.caption * 1.44) }
            Text { id: probe; visible: false; width: words.width; textFormat: Text.StyledText; wrapMode: Text.Wrap; font: said.font; onFontChanged: win.fit(); onWidthChanged: win.fit() }
            Image {
              id: face
              width: Style.space(40); height: width
              y: Math.max(0, (parent.resting - height) / 2)
              source: root.chat ? "file://" + root.picture(root.chat).split("/").map(encodeURIComponent).join("/") : ""
              sourceSize { width: face.width * Screen.devicePixelRatio; height: face.width * Screen.devicePixelRatio }
              fillMode: Image.PreserveAspectCrop
            }
            Column {
              id: words
              x: face.width + Style.space(12)
              y: Math.max(0, face.y + (face.height - parent.textHeight) / 2)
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
                text: root.rich(root.shown)
                textFormat: Text.StyledText
                linkColor: Commons.Color.accent
                onLinkActivated: function(url) { root.follow(url) }
                HoverHandler { enabled: said.hoveredLink !== ""; cursorShape: Qt.PointingHandCursor }
                wrapMode: Text.Wrap
                maximumLineCount: root.maxRows; elide: Text.ElideRight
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
              else if (event.key === Qt.Key_Tab) root.step(1)
              else if (event.key === Qt.Key_Backtab) root.step(-1)
              else return
              event.accepted = true
            }
          }

          Text {
            visible: win.answering
            width: parent.width
            wrapMode: Text.Wrap
            text: SendKey.label(root.sendKeys[0]).replace(/ /g, "") + " send   Ctrl+O open   Esc close"
              + (root.waiting || root.round.length > 1 ? "\nTab/Shift+Tab next/prev" + (root.waiting ? " (" + root.waiting + " unread)" : "") : "")
            textFormat: Text.PlainText
            color: content.dim
            font { family: Style.font.family; pixelSize: Style.font.caption }
          }
        }
      }
    }
  }
}
