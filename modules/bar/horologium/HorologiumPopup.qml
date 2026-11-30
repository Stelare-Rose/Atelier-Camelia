import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.utils

BarPopup {
  id: root

  // The widget sits in the middle of the bar, so centre the card under it
  align: BarPopup.Align.Center

  readonly property int labelWidth: 64

  SystemClock {
    id: clock
    precision: SystemClock.Seconds
  }

  ColumnLayout {
    width: 260
    spacing: Theme.barSpacing

    StyledText {
      Layout.fillWidth: true
      text: Horologium.active ? Horologium.eventName : "No active event"
      font.bold: true
      font.pixelSize: Theme.sizeLarge
      elide: Text.ElideRight
    }

    // Project
    RowLayout {
      Layout.fillWidth: true
      visible: Horologium.active
      spacing: Theme.barSpacing

      StyledText {
        Layout.preferredWidth: root.labelWidth
        text: "Project"
        color: Theme.muted
      }

      Rectangle {
        Layout.alignment: Qt.AlignVCenter
        visible: Horologium.projectColor !== ""
        implicitWidth: 8
        implicitHeight: 8
        radius: width / 2
        color: Theme.accentByName(Horologium.projectColor)
      }

      StyledText {
        Layout.fillWidth: true
        text: Horologium.projectName !== "" ? Horologium.projectName : "None"
        color: Horologium.projectName !== "" ? Theme.foreground : Theme.muted
        elide: Text.ElideRight
      }
    }

    // Tags
    RowLayout {
      Layout.fillWidth: true
      visible: Horologium.active
      spacing: Theme.barSpacing

      StyledText {
        Layout.preferredWidth: root.labelWidth
        Layout.alignment: Qt.AlignTop
        text: "Tags"
        color: Theme.muted
      }

      Flow {
        Layout.fillWidth: true
        spacing: 4

        StyledText {
          visible: Horologium.tags.length === 0
          text: "None"
          color: Theme.muted
        }

        Repeater {
          model: Horologium.tags

          delegate: Rectangle {
            id: chip

            required property var modelData

            implicitHeight: 20
            implicitWidth: chipRow.implicitWidth + 12
            radius: height / 2
            color: Theme.surface

            Row {
              id: chipRow
              anchors.centerIn: parent
              spacing: 4

              Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                radius: width / 2
                color: chip.modelData.color !== "" ? Theme.accentByName(chip.modelData.color) : Theme.accentFor(chip.modelData.name)
              }

              StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.modelData.name
                font.pixelSize: Theme.sizeSmall
              }
            }
          }
        }
      }
    }

    // Started
    RowLayout {
      Layout.fillWidth: true
      visible: Horologium.active

      StyledText {
        Layout.preferredWidth: root.labelWidth
        text: "Started"
        color: Theme.muted
      }

      StyledText {
        Layout.fillWidth: true
        text: Qt.formatDateTime(new Date(Horologium.startMs), "ddd d MMM, HH:mm")
      }
    }

    // Elapsed (live)
    RowLayout {
      Layout.fillWidth: true
      visible: Horologium.active

      StyledText {
        Layout.preferredWidth: root.labelWidth
        text: "Elapsed"
        color: Theme.muted
      }

      StyledText {
        Layout.fillWidth: true
        text: Format.duration((clock.date.getTime() - Horologium.startMs) / 1000)
      }
    }

    // Content hash (fingerprint)
    ColumnLayout {
      Layout.fillWidth: true
      visible: Horologium.active && Horologium.fingerprint !== ""
      spacing: 2

      StyledText {
        text: "Content hash"
        color: Theme.muted
      }

      StyledText {
        Layout.fillWidth: true
        text: Horologium.fingerprint
        isMono: true
        font.pixelSize: Theme.sizeSmall
        color: Theme.muted
        elide: Text.ElideRight
      }
    }

    StyledText {
      Layout.fillWidth: true
      visible: !Horologium.active
      text: "Nothing is being tracked"
      color: Theme.muted
    }
  }
}
