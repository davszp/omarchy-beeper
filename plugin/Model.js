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
