import QtQuick
import Quickshell
import qs.Commons as Commons
import "plugin" as Plugin

// The widget by itself, printing its state.
PanelWindow {
  anchors { top: true; left: true; right: true }
  implicitHeight: 32
  color: Commons.Color.background
  Plugin.BarWidget {
    id: widget
    anchors.centerIn: parent
    function find(item) {
      if (item.objectName === "unreadDot") return item
      for (var i = 0; i < item.children.length; i++) { var found = find(item.children[i]); if (found) return found }
      return null
    }
    readonly property string now: "STATE running=" + running + " unread=" + unread
    function say() { console.log(now + " dot=" + find(widget).visible) }
    onNowChanged: Qt.callLater(say)
    Component.onCompleted: say()
  }
}
