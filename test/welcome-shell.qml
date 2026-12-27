import QtQuick
import Quickshell
import Quickshell.Io
import "plugin" as Plugin

// The service and a bar on two monitors, saving to shell.json as the shell does.
ShellRoot {
  Plugin.Service {}
  QtObject {
    id: api
    property var shell: QtObject {
      function updateEntryInline(id, settings) {
        Quickshell.execDetached(["sh", "-c", 'echo "$1" >"$2.new"; mv "$2.new" "$2"', "sh",
          JSON.stringify({ bar: { layout: { right: [Object.assign({ id: id }, settings)] } } }), Quickshell.env("HOME") + "/.config/omarchy/shell.json"])
        return true
      }
    }
    property string position: "top"
    property bool vertical: false
    property int barSize: 32
    function registerClickTarget(t) {}
    function unregisterClickTarget(t) {}
    function requestPopout(o) {}
    function releasePopout(o) {}
  }
  Item {
    Repeater { model: 2; Plugin.BarWidget { bar: api; settings: ({ showUnreadDot: false }); onOpenedChanged: console.log("OPEN " + opened) } }
  }
}
