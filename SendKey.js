.pragma library

// Which key sends a quick reply: the one Beeper uses, or one of your own.
// Keys are written as Beeper writes them, such as "ctrl+enter".

var ID = "io.github.davszp.omarchy-beeper"
var OPEN = "ctrl+o"   // in the reply field: go on in Beeper
var MODIFIERS = ["ctrl", "alt", "shift", "command"]
var ALIASES = { control: "ctrl", mod: "ctrl", option: "alt", meta: "command", "return": "enter", esc: "escape" }

function parse(text) {
  try { return JSON.parse(text) || {} } catch (e) { return {} }
}

function normal(key) {
  var parts = String(key).toLowerCase().trim().split("+").map(function (p) { p = p.trim(); return ALIASES.hasOwnProperty(p) ? ALIASES[p] : p })
  var held = MODIFIERS.filter(function (m) { return parts.indexOf(m) >= 0 })
  var rest = parts.filter(function (p) { return p && MODIFIERS.indexOf(p) < 0 })
  return rest.length === 1 ? held.concat(rest).join("+") : ""
}

// Beeper keeps only changed shortcuts, as "ctrl+enter" or {keys, disabled}, and
// separates alternatives with ", ". Without one it sends with Enter.
function fromBeeper(config) {
  var saved = (parse(config).keybindings || {}).SEND_MESSAGE
  if (saved && saved.keys) saved = saved.disabled ? "" : [].concat(saved.keys).join(", ")
  var keys = String(saved || "").split(", ").map(normal).filter(function (k) { return k })
  return keys.length && keys[0] !== "disabled" && keys[0] !== "default" ? keys : ["enter"]
}

// The widget's entry in shell.json, wherever in the bar it is.
function entry(node) {
  if (!node || typeof node !== "object") return null
  if (node.id === ID) return node
  for (var k in node) { var found = entry(node[k]); if (found) return found }
  return null
}

function choose(settings, config) {
  var own = settings && settings.replyLikeBeeper === false
  return own ? [normal(settings.replySendKey || "enter") || "enter"] : fromBeeper(config)
}

function label(key) {
  return key.split("+").map(function (p) { return p === "command" ? "Super" : p.charAt(0).toUpperCase() + p.slice(1) }).join(" + ")
}

function name(key) {
  var named = {}
  named[Qt.Key_Return] = named[Qt.Key_Enter] = "enter"
  named[Qt.Key_Space] = "space"; named[Qt.Key_Plus] = "plus"
  named[Qt.Key_Up] = "up"; named[Qt.Key_Down] = "down"; named[Qt.Key_Left] = "left"; named[Qt.Key_Right] = "right"
  named[Qt.Key_Backspace] = "backspace"; named[Qt.Key_Delete] = "delete"; named[Qt.Key_Home] = "home"; named[Qt.Key_End] = "end"
  if (named[key]) return named[key]
  if (key >= Qt.Key_F1 && key <= Qt.Key_F24) return "f" + (key - Qt.Key_F1 + 1)
  return key > 32 && key < 127 ? String.fromCharCode(key).toLowerCase() : ""
}

// "" while only modifiers are held.
function fromEvent(event) {
  var key = name(event.key), m = event.modifiers
  if (!key) return ""
  return [m & Qt.ControlModifier ? "ctrl" : "", m & Qt.AltModifier ? "alt" : "", m & Qt.ShiftModifier ? "shift" : "",
          m & Qt.MetaModifier ? "command" : "", key].filter(function (p) { return p }).join("+")
}

// Why a key cannot be the send key, or "". What types or edits text has to
// keep doing that, and Omarchy's own shortcuts use Super.
function problem(key) {
  var parts = key.split("+"), last = parts[parts.length - 1]
  if (parts.indexOf("command") >= 0) return "Super belongs to Omarchy's shortcuts"
  if (last === "enter") return ""
  if (key === OPEN) return label(key) + " opens the chat in Beeper"
  if (parts.indexOf("ctrl") < 0 && parts.indexOf("alt") < 0) return "Use Enter, or hold Ctrl or Alt"
  if (/^(up|down|left|right|backspace|delete|home|end)$/.test(last) || (parts.indexOf("alt") < 0 && /^[acvxyz]$/.test(last)))
    return label(key) + " is used for text editing"
  return ""
}
