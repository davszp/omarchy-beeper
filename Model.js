.pragma library

// Beeper's tray icon. Its id is Chromium's "<app name>_status_icon_<n>".
function find(items) {
  for (var i = 0; i < items.length; i++) {
    if (/^Beeper/i.test(items[i].id || "")) return items[i]
  }
  return null
}

// Beeper keeps its unread count in the icon's tooltip: "Beeper [3]".
function unread(tooltip) {
  var match = /\[(\d+)\]\s*$/.exec(tooltip || "")
  return match ? parseInt(match[1], 10) : 0
}

function tooltip(running, count) {
  if (!running) return "Beeper (not running)"
  return count > 0 ? "Beeper: " + count + " unread" : "Beeper"
}

// Raised with SETUP in the install script when the setup has to run again.
var SETUP = 1

var LIVE = "It turns on Chromium's remote control for Beeper, which could read chats and send messages. "
  + "So it is locked to one small helper that only hands over the style file. README.md has the details."

// The pages that ask something. A button is [label, what it does].
// `exposed`: the system lets programs debug each other, see README.md.
function page(name, running, exposed) {
  var warning = exposed ? "\n\nWarning: this system lets programs take over each other (kernel.yama.ptrace_scope is 0), and with live theming "
    + "that includes Beeper's remote control. README.md says how to close this." : ""
  var restart = running ? " Beeper restarts once." : ""
  return {
    missing: { title: "Beeper is not installed", text: "Install the package beeper-bin, then come back here.", buttons: [["Close", "close"]] },
    setup: {
      title: "Set up Beeper for Omarchy",
      text: "Beeper will open instantly and follow your theme, font and font size. You can switch off each of them afterwards.\n\n"
        + "This starts Beeper hidden at login, and adds a line to hyprland.lua, a launcher entry and a small theme service. "
        + "Uninstall puts everything back." + restart + warning,
      buttons: [["Set up", "setup"], ["Not now", "close"]]
    },
    liveOn: { title: "Turn on live theming?", text: "Beeper then changes together with your theme. Without it, a new look shows when Beeper next starts.\n\n" + LIVE + restart + warning,
      buttons: [["Turn on", "liveOn"], ["Cancel", "settings"]] },
    liveOff: { title: "Turn off live theming?", text: "The remote control is switched off. A new look then shows when Beeper next starts." + restart,
      buttons: [["Turn off", "liveOff"], ["Cancel", "settings"]] },
    replyOn: { title: "Turn on message notifications?", text: "New messages show as Omarchy cards. Super and the comma key replies without opening Beeper.\n\n"
        + "For that, Beeper has to give access. It asks you in its own window, and nothing is connected until you allow it there.\n\n"
        + "The access can read your chats and send messages. One small helper on this computer has it, and only sends what you type. Opening a reply marks those messages as seen. "
        + "Turning this off takes the access back.\n\nSwitch off notifications in Beeper's own settings, or you get everything twice.",
      buttons: [["Ask Beeper", "replyOn"], ["Cancel", "settings"]] },
    uninstall: { title: "Uninstall?", text: "Puts everything back as it was before the setup, and removes this plugin. Beeper itself, your chats and accounts stay." + restart,
      buttons: [["Uninstall", "uninstall"], ["Cancel", "settings"]] }
  }[name] || null
}

// The switches in the settings panel, on unless switched off or marked `off`.
// The last two only show with message notifications. Keep the manifest's
// schema the same.
var settings = [
  { key: "followTheme", label: "Theme colors", description: "Match the Omarchy theme" },
  { key: "followFont", label: "Font", description: "Use the Omarchy font" },
  { key: "followTerminalFontSize", label: "Font size", description: "Match the default terminal" },
  { key: "liveTheming", label: "Live theming", description: "Change the look while Beeper runs", off: true },
  { key: "showUnreadDot", label: "Unread dot", description: "Mark unread messages in the bar" },
  { key: "messageNotifications", label: "Message notifications", description: "Message cards with quick reply", off: true },
  { key: "keepInHistory", label: "Keep in notification history", description: "Omarchy's, for up to 24 hours" },
  { key: "replyLikeBeeper", label: "Quick reply sends like Beeper", description: "" }
]
