import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Bluetooth
import qs.config
import qs.components

// One Bluetooth device: icon, name, battery, and the connect/pair flow.
// Clicking connects/disconnects (or pairs an unknown device); paired devices can
// be forgotten on hover.
Rectangle {
  id: root

  required property var device

  readonly property string iconSource: device.icon ? Quickshell.iconPath(device.icon, true) : ""

  readonly property string stateHint: {
    if (device.pairing)
      return "Pairing…";
    if (device.state === BluetoothDeviceState.Connecting)
      return "Connecting…";
    if (device.state === BluetoothDeviceState.Disconnecting)
      return "Disconnecting…";
    if (device.batteryAvailable)
      return Math.round(device.battery * 100) + "%";
    return "";
  }

  function activate() {
    if (device.connected)
      device.disconnect();
    else if (device.paired || device.bonded)
      device.connect();
    else {
      device.trusted = true;
      device.pair();
    }
  }

  implicitHeight: row.implicitHeight + 12
  radius: Theme.workspaceRadius
  color: rowHover.hovered ? Theme.shade(Theme.surface, 0.15) : Theme.surface

  HoverHandler {
    id: rowHover
  }

  // Behind the content, so name/icon clicks fall through while the forget button
  // keeps its own clicks.
  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.activate()
  }

  RowLayout {
    id: row

    anchors {
      left: parent.left
      right: parent.right
      verticalCenter: parent.verticalCenter
      leftMargin: 8
      rightMargin: 8
    }
    spacing: 8

    // Device icon, with a Bluetooth glyph fallback
    Item {
      implicitWidth: Theme.workspaceIconSize
      implicitHeight: Theme.workspaceIconSize

      IconImage {
        anchors.fill: parent
        visible: root.iconSource !== ""
        source: root.iconSource
      }

      StyledText {
        anchors.centerIn: parent
        visible: root.iconSource === ""
        isMono: true
        text: "\u{F00AF}" // nf-md-bluetooth
        color: root.device.connected ? Theme.accent : Theme.foreground
        font.pixelSize: Theme.workspaceIconSize
      }
    }

    StyledText {
      Layout.fillWidth: true
      text: root.device.name ?? ""
      font.family: Theme.fontHeading
      font.weight: root.device.connected ? 600 : 400
      elide: Text.ElideRight
    }

    StyledText {
      visible: root.stateHint !== ""
      text: root.stateHint
      color: Theme.muted
      font.pixelSize: Theme.sizeSmall
    }

    StyledText {
      visible: root.device.connected
      isMono: true
      text: "\u{F012C}" // nf-md-check
      color: Theme.success
    }

    StyledText {
      visible: (root.device.paired || root.device.bonded) && rowHover.hovered
      isMono: true
      text: "\u{F01B4}" // nf-md-delete
      color: forgetArea.containsMouse ? Theme.error : Theme.muted

      MouseArea {
        id: forgetArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.device.forget()
      }
    }
  }
}
