import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.config
import qs.modules.bar.tray

// System tray: one icon per StatusNotifierItem, sharing a single context-menu
// overlay. Named Tray to avoid colliding with Quickshell's SystemTray singleton.
Row {
  id: root

  spacing: Theme.workspaceSpacing

  Repeater {
    model: SystemTray.items

    delegate: TrayItem {
      anchors.verticalCenter: parent.verticalCenter
      menu: trayMenu
    }
  }

  TrayMenu {
    id: trayMenu
  }
}
