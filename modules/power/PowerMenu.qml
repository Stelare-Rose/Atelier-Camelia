import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

// Full-screen power menu: dims the whole screen and slides a bar-style panel in
// from the left with session actions. Opened via the Power service (IPC).
PanelWindow {
  id: root

  required property var screen
  property bool focused: false

  readonly property bool open: Power.open
  readonly property bool shown: open || fadeTimer.running

  readonly property int shadowRoom: Theme.shadowBlurMax + Theme.shadowOffset
  readonly property int panelWidth: 300

  readonly property string userName: Quickshell.env("USER") || "there"
  property real uptimeSeconds: 0

  readonly property var options: [
    { icon: "\u{F033E}", label: "Lock", action: () => { Power.hide(); Lock.lock(); } }, // lock
    { icon: "\u{F0343}", label: "Close Niri", action: () => Power.quitNiri() },          // logout
    { icon: "\u{F0425}", label: "Shut Down", action: () => Power.shutdown() },           // power
    { icon: "\u{F0709}", label: "Restart", action: () => Power.restart() }               // restart
  ]
  property int selectedIndex: 0

  function greeting() {
    const hour = clock.date.getHours();
    if (hour < 5) return "Good night";
    if (hour < 12) return "Good morning";
    if (hour < 18) return "Good afternoon";
    if (hour < 22) return "Good evening";
    return "Good night";
  }

  function formatUptime(seconds) {
    const d = Math.floor(seconds / 86400);
    const h = Math.floor((seconds % 86400) / 3600);
    const m = Math.floor((seconds % 3600) / 60);
    if (d > 0) return "up " + d + "d " + h + "h";
    if (h > 0) return "up " + h + "h " + m + "m";
    return "up " + m + "m";
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  // /proc/uptime: "<uptime> <idle>" in seconds; refreshed when the menu opens
  FileView {
    id: uptimeView
    path: "/proc/uptime"
    onLoaded: root.uptimeSeconds = Number(text().split(" ")[0]) || 0
  }

  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }

  color: "transparent"
  visible: shown

  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "camelia-power"
  WlrLayershell.keyboardFocus: (open && focused) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  // Keep the window alive for the slide/fade-out after closing
  onOpenChanged: {
    if (open) {
      fadeTimer.stop();
      uptimeView.reload();
      selectedIndex = 0;
    } else {
      fadeTimer.restart();
    }
  }

  Timer {
    id: fadeTimer
    interval: Theme.revealDuration
  }

  // Keyboard nav (only the focused output grabs the keyboard): up/down or k/j
  // move the selection, Enter runs it, Escape cancels.
  Item {
    anchors.fill: parent
    focus: root.open && root.focused

    Keys.onEscapePressed: Power.hide()
    Keys.onUpPressed: root.selectedIndex = (root.selectedIndex - 1 + root.options.length) % root.options.length
    Keys.onDownPressed: root.selectedIndex = (root.selectedIndex + 1) % root.options.length
    Keys.onReturnPressed: root.options[root.selectedIndex].action()
    Keys.onEnterPressed: root.options[root.selectedIndex].action()
    Keys.onPressed: event => {
      if (event.key === Qt.Key_K)
        root.selectedIndex = (root.selectedIndex - 1 + root.options.length) % root.options.length;
      else if (event.key === Qt.Key_J)
        root.selectedIndex = (root.selectedIndex + 1) % root.options.length;
    }
  }

  // Dim scrim over the whole screen; clicking it cancels
  Rectangle {
    anchors.fill: parent
    color: "black"
    opacity: root.open ? 0.5 : 0

    Behavior on opacity {
      NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic }
    }

    MouseArea {
      anchors.fill: parent
      onClicked: Power.hide()
    }
  }

  // Left panel, attached to the screen edge (left corners square), sliding in
  Item {
    id: panelSlot

    x: 0
    y: Theme.barMargin
    width: root.panelWidth
    height: parent.height - Theme.barMargin * 2

    transform: Translate {
      x: root.open ? 0 : -(root.panelWidth + root.shadowRoom)

      Behavior on x {
        NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic }
      }
    }

    Shadow {
      target: panel
      offsetX: Theme.shadowOffset
      offsetY: 0
    }

    Rectangle {
      id: panel

      anchors.fill: parent
      color: Theme.background
      topLeftRadius: 0
      bottomLeftRadius: 0
      topRightRadius: Theme.barRadius
      bottomRightRadius: Theme.barRadius

      // Swallow clicks on the panel background so they don't dismiss
      MouseArea {
        anchors.fill: parent
      }

      Column {
        anchors {
          top: parent.top
          left: parent.left
          right: parent.right
          margins: Theme.barEndPadding
          topMargin: Theme.barEndPadding + 4
        }
        spacing: 2

        StyledText {
          text: Qt.formatTime(clock.date, "HH:mm")
          font.pixelSize: 39
          font.family: Theme.fontHeading
          font.weight: 500
        }

        StyledText {
          text: Qt.formatDate(clock.date, "dddd, d MMMM")
          color: Theme.muted
        }

        Item {
          width: 1
          height: 6
        }

        StyledText {
          text: root.greeting() + ", " + root.userName
          color: Theme.accent
        }
      }

      StyledText {
        anchors {
          left: parent.left
          bottom: parent.bottom
          margins: Theme.barEndPadding
        }
        text: root.formatUptime(root.uptimeSeconds)
        color: Theme.muted
        font.pixelSize: Theme.sizeSmall
      }

      Column {
        anchors.centerIn: parent
        width: parent.width - Theme.barSidePadding * 2
        spacing: Theme.barSpacing

        Repeater {
          model: root.options

          delegate: Rectangle {
            id: option

            required property var modelData
            required property int index
            readonly property bool active: optionHover.hovered || root.selectedIndex === index

            width: parent.width
            height: 48
            radius: Theme.workspaceRadius
            color: active ? Qt.alpha(Theme.accent, 0.15) : "transparent"

            HoverHandler {
              id: optionHover
              onHoveredChanged: if (hovered) root.selectedIndex = option.index
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: option.modelData.action()
            }

            Row {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              anchors.leftMargin: Theme.barEndPadding
              spacing: Theme.barSpacing

              StyledText {
                anchors.verticalCenter: parent.verticalCenter
                isMono: true
                text: option.modelData.icon
                color: Theme.accent
                font.pixelSize: Theme.sizeLarge
              }

              StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: option.modelData.label
                font.pixelSize: Theme.sizeLarge
              }
            }
          }
        }
      }
    }
  }
}
