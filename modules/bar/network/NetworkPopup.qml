import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

BarPopup {
  id: root

  // Networks matching the search box, by SSID (case-insensitive)
  readonly property var filtered: {
    const query = searchField.text.trim().toLowerCase();
    if (query === "")
      return Network.networks;
    return Network.networks.filter(n => n.ssid.toLowerCase().includes(query));
  }

  // Drop the search text whenever the popup closes, so it opens fresh.
  // (A Connections, not onOpenChanged, so the instance's own handler survives.)
  Connections {
    target: root
    function onOpenChanged() {
      if (!root.open)
        searchField.clear();
    }
  }

  ColumnLayout {
    width: 300
    spacing: Theme.barSpacing

    RowLayout {
      Layout.fillWidth: true
      spacing: Theme.barSpacing

      StyledText {
        Layout.fillWidth: true
        text: "Wi-Fi"
        font.family: Theme.fontHeading
        font.weight: 600
      }

      StyledText {
        visible: Network.wifiPresent && Network.wifiEnabled
        isMono: true
        text: "\u{F0450}" // nf-md-refresh
        color: rescanArea.containsMouse ? Theme.accent : Theme.muted

        MouseArea {
          id: rescanArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Network.rescan()
        }
      }

      Rectangle {
        visible: Network.wifiPresent
        implicitWidth: 36
        implicitHeight: 20
        radius: height / 2
        color: Network.wifiEnabled ? Theme.accent : Theme.surfaceAlt

        Rectangle {
          width: 16
          height: 16
          radius: height / 2
          color: Theme.background
          anchors.verticalCenter: parent.verticalCenter
          x: Network.wifiEnabled ? parent.width - width - 2 : 2

          Behavior on x {
            NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic }
          }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: Network.setWifiEnabled(!Network.wifiEnabled)
        }
      }
    }

    StyledText {
      Layout.fillWidth: true
      visible: !Network.wifiPresent
      text: "No Wi-Fi adapter"
      color: Theme.muted
    }

    StyledText {
      Layout.fillWidth: true
      visible: Network.wifiPresent && !Network.wifiEnabled
      text: "Wi-Fi is off"
      color: Theme.muted
    }

    StyledTextField {
      id: searchField

      Layout.fillWidth: true
      visible: Network.wifiPresent && Network.wifiEnabled
      placeholder: "Search networks"
    }

    Item {
      Layout.fillWidth: true
      Layout.preferredHeight: 260
      visible: Network.wifiPresent && Network.wifiEnabled
      clip: true

      ListView {
        id: list

        anchors.fill: parent
        model: root.filtered
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds

        delegate: NetworkRow {
          required property var modelData

          width: list.width
          network: modelData
        }
      }

      StyledText {
        anchors.centerIn: parent
        visible: list.count === 0 && searchField.text.trim() !== ""
        text: "No matching networks"
        color: Theme.muted
      }
    }

    StyledText {
      Layout.fillWidth: true
      visible: Network.lastError !== ""
      text: Network.lastError
      color: Theme.error
      font.pixelSize: Theme.sizeSmall
      wrapMode: Text.Wrap
    }
  }
}
