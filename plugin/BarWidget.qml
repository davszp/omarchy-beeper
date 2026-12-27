import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.Commons
import qs.Ui
import "Model.js" as Model

// Beeper in the bar. Everything shown here comes from Beeper's own tray icon,
// which tells the shell about each change, so there is nothing to poll.
BarWidget {
  id: root
  moduleName: "io.github.davszp.beeper"

  readonly property string command: Quickshell.env("HOME") + "/.local/bin/beeper-omarchy"
  readonly property var trayItem: Model.find(SystemTray.items.values)
  readonly property bool running: trayItem !== null
  readonly property int unread: running ? Model.unread(trayItem.tooltipTitle) : 0

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.setting("icon", String.fromCodePoint(0xF0361))
    fontSize: Style.font.icon
    dimmed: !root.running
    tooltipText: Model.tooltip(root.running, root.unread)
    onPressed: function (b) {
      if (b === Qt.LeftButton) Quickshell.execDetached([root.command, "open"])
      else if (b === Qt.RightButton) Quickshell.execDetached([root.command, "menu"])
    }

    Rectangle {
      objectName: "unreadDot"
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.rightMargin: Style.space(3)
      anchors.topMargin: Style.space(4)
      width: Style.space(5)
      height: width
      radius: width / 2
      visible: root.unread > 0
      color: Color.accent
    }
  }
}
