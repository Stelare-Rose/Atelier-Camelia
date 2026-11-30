import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

BarPopup {
  id: root

  ColumnLayout {
    width: 300
    spacing: Theme.barSpacing

    // Header: title, rescan, radio toggle
    RowLayout {
      Layout.fillWidth: true
      spacing: Theme.barSpacing

      StyledText {
        Layout.fillWidth: true
        text: "Wi-Fi"
        font.bold: true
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

      // Radio on/off switch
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

    // Empty states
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

    // Network list
    Item {
      Layout.fillWidth: true
      Layout.preferredHeight: 260
      visible: Network.wifiPresent && Network.wifiEnabled
      clip: true

      ListView {
        id: list

        anchors.fill: parent
        model: Network.networks
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds

        delegate: NetworkRow {
          required property var modelData

          width: list.width
          network: modelData
        }
      }
    }

    // Last connection error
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
