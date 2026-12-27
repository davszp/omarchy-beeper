import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "plugin" as Plugin

// A bar with only this widget, on a headless compositor. It keeps settings the
// way the shell does: saved to the entry, then handed back to the widget.
PanelWindow {
  id: win
  anchors { top: true; left: true; right: true }
  implicitHeight: 32
  color: Commons.Color.background

  QtObject {
    id: api
    property var activePopout: null
    property string position: "top"
    property bool vertical: false
    property int barSize: 32
    property color foreground: Commons.Color.foreground
    property color barForeground: Commons.Color.foreground
    property color background: Commons.Color.background
    property color urgent: "red"
    property string fontFamily: Style.font.family
    property bool foregroundAnimationEnabled: false
    property var shell: QtObject {
      function updateEntryInline(id, settings) {
        widget.settings = settings
        console.log("SAVED " + id + " " + JSON.stringify(settings))
        return true
      }
    }
    function requestPopout(o) { activePopout = o }
    function releasePopout(o) { activePopout = null }
    function registerClickTarget(t) {}
    function unregisterClickTarget(t) {}
    function showTooltip(t, s) {}
    function hideTooltip(t) {}
    function notePopoutCard(c) {}
    function popoutCardFor(o) { return null }
    function targetBelongsToWindow(t, w) { return false }
  }

  Plugin.BarWidget {
    id: widget
    bar: api
    anchors.right: parent.right; anchors.rightMargin: 300
    anchors.verticalCenter: parent.verticalCenter
    onOpenedChanged: console.log("OPEN " + opened)
    onUnreadChanged: console.log("UNREAD " + unread)
  }
  IpcHandler {
    target: "test"
    function move(dx: int, dy: int): int { widget.moveCursor(dx, dy); return widget.cursor }
    function page(): string { return widget.pageName }
    function warns(scope: string): bool { if (scope) widget.tracing.path = scope; return /Warning/.test(widget.page.text) }
    function choice(): bool { return widget.liveChoice }
    function reset(): void { widget.settings = {}; widget.cursor = -1 }
    function enter(): void { widget.activateCursor() }
  }
}
