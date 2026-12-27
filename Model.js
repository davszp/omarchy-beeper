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

var LIVE = "Enables Chromium remote debugging for Beeper, which allows reading chats and sending messages. "
  + "Access is locked to one small helper that only injects CSS. See README.md for details."

// The pages that ask something. A button is [label, what it does].
// `exposed`: the system lets programs debug each other, see docs/security.md.
function page(name, running, exposed) {
  var warning = exposed ? "\n\nWarning: this system lets your programs debug each other (kernel.yama.ptrace_scope is 0 or missing), "
    + "including Beeper's remote debugging when live theming is on. See docs/security.md to fix this." : ""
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
    liveOn: { title: "Turn on live theming?", text: "Beeper updates immediately with your theme and font. Without it, changes apply on next start.\n\n" + LIVE + restart + warning,
      buttons: [["Turn on", "liveOn"], ["Cancel", "settings"]] },
    liveOff: { title: "Turn off live theming?", text: "Remote debugging will be turned off. Theme and font changes apply on next start." + restart,
      buttons: [["Turn off", "liveOff"], ["Cancel", "settings"]] },
    replyOn: { title: "Turn on message notifications?", text: "New messages appear as Omarchy notifications. Press Super + , to reply without opening Beeper.\n\n"
        + "This requires Beeper's local API. Beeper asks for your approval in its own window, and nothing connects until you allow it.\n\n"
        + "Access allows reading your chats and sending messages. One small local helper holds the token and only sends what you type. Opening a reply marks those messages as read. "
        + "Turning this off revokes access.\n\nTurn off notifications in Beeper's own settings to avoid duplicates.",
      buttons: [["Ask Beeper", "replyOn"], ["Cancel", "settings"]] },
    uninstall: { title: "Uninstall?", text: "Restores files changed by setup and removes this plugin. Beeper itself, your chats and your accounts stay." + restart,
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
  { key: "liveTheming", label: "Live theming", description: "Update appearance while Beeper runs", off: true },
  { key: "showUnreadDot", label: "Unread dot", description: "Mark unread messages in the bar" },
  { key: "messageNotifications", label: "Message notifications", description: "Notifications with quick reply", off: true },
  { key: "keepInHistory", label: "Keep in notification history", description: "Saved by Omarchy for up to 24 hours" },
  { key: "replyLikeBeeper", label: "Use Beeper's send key", description: "" }
]
