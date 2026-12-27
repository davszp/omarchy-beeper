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

// The switches in the settings panel, on unless switched off or marked `off`.
// The last one only shows with message notifications. Keep the manifest's
// schema the same.
var settings = [
  { key: "followTheme", label: "Theme colors", description: "Match the Omarchy theme" },
  { key: "followFont", label: "Font", description: "Use the Omarchy font" },
  { key: "followTerminalFontSize", label: "Font size", description: "Match the default terminal" },
  { key: "showUnreadDot", label: "Unread dot", description: "Mark unread messages in the bar" },
  { key: "messageNotifications", label: "Message notifications", description: "Message cards with quick reply", off: true },
  { key: "replyLikeBeeper", label: "Quick reply sends like Beeper", description: "" }
]
