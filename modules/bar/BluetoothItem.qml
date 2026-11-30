import QtQuick
import Quickshell.Bluetooth
import qs.config
import qs.services
import qs.modules.bar.bluetooth

StatItem {
  id: root

  readonly property alias popup: popup

  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool enabled: adapter?.enabled ?? false
  readonly property var connectedDevice: Bluetooth.devices.values.find(device => device.connected) ?? null

  icon: {
    if (!adapter || !enabled)
      return "\u{F00B2}"; // nf-md-bluetooth_off
    if (connectedDevice)
      return "\u{F00B1}"; // nf-md-bluetooth_connect
    return "\u{F00AF}";   // nf-md-bluetooth
  }
  label: {
    if (!adapter)
      return "Off";
    if (connectedDevice)
      return connectedDevice.name;
    return enabled ? "On" : "Off";
  }
  textColor: (adapter && enabled) ? Theme.accent : Theme.muted

  HoverHandler {
    id: hover
  }

  BluetoothPopup {
    id: popup

    anchorItem: root
    triggerHovered: hover.hovered

    // Scan only while the popup is open
    onOpenChanged: {
      if (root.adapter && root.enabled)
        root.adapter.discovering = open;
    }
  }
}
