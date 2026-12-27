import QtQuick
import Quickshell
import qs.Commons
import "plugin" as Plugin

// Shows the widget large enough to look at, and prints its state.
FloatingWindow {
  implicitWidth: 200; implicitHeight: 60
  color: Color.background
  Plugin.BarWidget {
    id: widget
    anchors.centerIn: parent
    onRunningChanged: console.log("STATE running=" + running + " unread=" + unread)
    onUnreadChanged: console.log("STATE running=" + running + " unread=" + unread)
  }
}
