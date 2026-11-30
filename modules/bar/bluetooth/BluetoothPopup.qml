import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.config
import qs.components

BarPopup {
  id: root

  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool enabled: adapter?.enabled ?? false

  // Connected first, then paired, then by name
  readonly property var devices: [...Bluetooth.devices.values].sort((a, b) => {
    if (a.connected !== b.connected)
      return a.connected ? -1 : 1;
    if (a.paired !== b.paired)
      return a.paired ? -1 : 1;
    return (a.name ?? "").localeCompare(b.name ?? "");
  })
  onVisibleChanged: {
    if (!adapter)
    return;
    adapter.discovering = visible && enabled;
  }
  onEnabledChanged: {
    if (adapter && visible)
    adapter.discovering = enabled;
  }

  ColumnLayout {
    width: 300
    spacing: Theme.barSpacing

    RowLayout {
      Layout.fillWidth: true
      spacing: Theme.barSpacing

      StyledText {
        Layout.fillWidth: true
        text: "Bluetooth"
        font.family: Theme.fontHeading
        font.weight: 600
      }

      StyledText {
        visible: root.enabled
        isMono: true
        text: "\u{F0450}" // nf-md-refresh
        color: rescanArea.containsMouse ? Theme.accent : Theme.muted

        MouseArea {
          id: rescanArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (root.adapter)
              root.adapter.discovering = true;
          }
        }
      }

      Rectangle {
        visible: root.adapter !== null
        implicitWidth: 36
        implicitHeight: 20
        radius: height / 2
        color: root.enabled ? Theme.accent : Theme.surfaceAlt

        Rectangle {
          width: 16
          height: 16
          radius: height / 2
          color: Theme.background
          anchors.verticalCenter: parent.verticalCenter
          x: root.enabled ? parent.width - width - 2 : 2

          Behavior on x {
            NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic }
          }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (root.adapter)
              root.adapter.enabled = !root.adapter.enabled;
          }
        }
      }
    }

    StyledText {
      Layout.fillWidth: true
      visible: root.adapter === null
      text: "No Bluetooth adapter"
      color: Theme.muted
    }

    StyledText {
      Layout.fillWidth: true
      visible: root.adapter !== null && !root.enabled
      text: "Bluetooth is off"
      color: Theme.muted
    }

    Item {
      Layout.fillWidth: true
      Layout.preferredHeight: 260
      visible: root.enabled
      clip: true

      ListView {
        id: list

        anchors.fill: parent
        model: root.devices
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds

        delegate: BluetoothRow {
          required property var modelData

          width: list.width
          device: modelData
        }
      }
    }
  }
}
