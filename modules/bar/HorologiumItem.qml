import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.utils
import qs.modules.bar.horologium

// Shows the event Horologium is currently tracking: name, live elapsed time, and
// a colored dot per project/tag. Muted "Idle" placeholder when nothing is running.
// Hovering reveals the full project/tags, start time, and content hash.
Row {
  id: root

  readonly property bool active: Horologium.active

  spacing: Theme.barSpacing

  SystemClock {
    id: clock
    precision: SystemClock.Seconds
  }

  HoverHandler {
    id: hover
  }

  HorologiumPopup {
    anchorItem: root
    triggerHovered: hover.hovered
  }

  StyledText {
    anchors.verticalCenter: parent.verticalCenter
    isMono: true
    text: "\u{F051B}" // nf-md-timer_outline
    color: root.active ? Theme.accent : Theme.muted
  }

  StyledText {
    anchors.verticalCenter: parent.verticalCenter
    visible: root.active
    text: Horologium.eventName
  }

  StyledText {
    anchors.verticalCenter: parent.verticalCenter
    visible: root.active
    color: Theme.muted
    text: Format.duration((clock.date.getTime() - Horologium.startMs) / 1000)
  }

  // Project + tag dots
  Row {
    anchors.verticalCenter: parent.verticalCenter
    visible: root.active
    spacing: 4

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      visible: Horologium.projectColor !== ""
      width: 8
      height: 8
      radius: width / 2
      color: Theme.accentByName(Horologium.projectColor)
    }

    Repeater {
      model: Horologium.tags

      delegate: Rectangle {
        required property var modelData

        anchors.verticalCenter: parent.verticalCenter
        width: 8
        height: 8
        radius: width / 2
        color: modelData.color !== "" ? Theme.accentByName(modelData.color) : Theme.accentFor(modelData.name)
      }
    }
  }

  StyledText {
    anchors.verticalCenter: parent.verticalCenter
    visible: !root.active
    text: "Idle"
    color: Theme.muted
  }
}
