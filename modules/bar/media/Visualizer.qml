import QtQuick
import qs.config
import qs.services

// Spectrum bars driven by the Cava service.
Item {
  id: root

  implicitHeight: 40

  Row {
    anchors.fill: parent
    spacing: 3

    Repeater {
      model: Cava.bars

      delegate: Item {
        required property int index

        width: (root.width - (Cava.bars - 1) * 3) / Cava.bars
        height: root.height

        Rectangle {
          anchors.bottom: parent.bottom
          width: parent.width
          height: 2 + (Cava.values[parent.index] ?? 0) * (root.height - 2)
          radius: width / 2
          color: Theme.accent

          Behavior on height {
            NumberAnimation { duration: 80; easing.type: Easing.OutCubic }
          }
        }
      }
    }
  }
}
