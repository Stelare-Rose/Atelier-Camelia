import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services
import qs.modules.bar

// ext-session-lock surface, one per screen. The compositor hides everything
// else while this is up, so the session is genuinely locked. Locking plays in
// two beats: the desktop snapshot taken at lock time (see Lock) frosts over,
// then the blur melts away into the clean wallpaper. Unlocking runs it in
// reverse: cards fade out, the wallpaper blurs back up into the frozen desktop,
// then unblurs to the sharp snapshot right as the live desktop is restored.
WlSessionLock {
  id: lock

  locked: Lock.locked

  WlSessionLockSurface {
    id: surface

    // Flipped a frame after the surface is created, so the desktop frosts over
    // rather than snapping to full blur the instant it locks.
    property bool revealed: false
    // Flipped once the frost is done, to melt the blur into the clean wallpaper.
    property bool settled: false
    // True while unlocking; drives the reverse exit sequence below.
    readonly property bool exiting: Lock.unlocking
    readonly property int revealDuration: 450
    readonly property int settleDuration: 650

    color: Theme.background

    Component.onCompleted: revealed = true

    Timer {
      interval: surface.revealDuration + 200
      running: surface.revealed
      onTriggered: surface.settled = true
    }

    // Unlock = the entrance in reverse. Cards fade (via their own Behaviors on
    // `exiting`), then the wallpaper blurs back up into the frozen desktop
    // (settled → false), then that snapshot unblurs to sharp (revealed → false).
    // Lock's unlockTimer releases the surface as this lands.
    onExitingChanged: {
      if (exiting)
        exitSequence.start();
    }

    SequentialAnimation {
      id: exitSequence

      PauseAnimation { duration: 300 }
      ScriptAction { script: surface.settled = false }
      PauseAnimation { duration: 400 }
      ScriptAction { script: surface.revealed = false }
    }

    SystemClock {
      id: clock
      precision: SystemClock.Seconds
    }

    // Desktop snapshot from lock time, frosting over.
    Image {
      id: shot
      anchors.fill: parent
      source: {
        const path = Lock.shots[surface.screen.name];
        return path ? "file://" + path : "file://" + Wallpaper.current;
      }
      fillMode: Image.PreserveAspectCrop
      visible: false
    }

    MultiEffect {
      anchors.fill: parent
      source: shot
      blurEnabled: true
      blur: surface.revealed ? 1.0 : 0.0
      blurMax: 64
      autoPaddingEnabled: false

      Behavior on blur {
        NumberAnimation { duration: surface.revealDuration; easing.type: Easing.OutCubic }
      }
    }

    // Wallpaper: crossfades in (while still blurred to match) once frosted, then
    // un-blurs to leave just the clean background image.
    Image {
      id: wall
      anchors.fill: parent
      source: "file://" + Wallpaper.current
      fillMode: Image.PreserveAspectCrop
      visible: false
    }

    MultiEffect {
      anchors.fill: parent
      source: wall
      blurEnabled: true
      blur: surface.settled ? 0.0 : 1.0
      blurMax: 64
      autoPaddingEnabled: false
      opacity: surface.settled ? 1.0 : 0.0

      Behavior on blur {
        NumberAnimation { duration: surface.settleDuration; easing.type: Easing.InOutCubic }
      }
      Behavior on opacity {
        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
      }
    }

    Shadow {
      target: statsCard
      opacity: statsCard.opacity
    }

    Rectangle {
      id: statsCard

      anchors.horizontalCenter: parent.horizontalCenter
      anchors.top: parent.top
      anchors.topMargin: Theme.barEndPadding * 2
      radius: Theme.barRadius
      color: Theme.background
      implicitWidth: stats.implicitWidth + Theme.barEndPadding * 2
      implicitHeight: stats.implicitHeight + Theme.barSidePadding * 2

      opacity: (surface.revealed && !surface.exiting) ? 1 : 0
      Behavior on opacity {
        NumberAnimation { duration: surface.revealDuration; easing.type: Easing.OutCubic }
      }

      Row {
        id: stats
        anchors.centerIn: parent
        spacing: Theme.barSpacing * 2

        Resources {}
        Battery {}
      }
    }

    Shadow {
      target: centerCard
      opacity: centerCard.opacity
    }

    Rectangle {
      id: centerCard

      anchors.centerIn: parent
      radius: Theme.barRadius
      color: Theme.background
      implicitWidth: centerCol.width + Theme.barEndPadding * 2
      implicitHeight: centerCol.implicitHeight + Theme.barEndPadding * 2

      opacity: surface.exiting ? 0 : 1
      Behavior on opacity {
        NumberAnimation { duration: surface.revealDuration; easing.type: Easing.OutCubic }
      }

      ColumnLayout {
        id: centerCol
        anchors.centerIn: parent
        width: 320
        spacing: Theme.barSpacing

        StyledText {
          Layout.alignment: Qt.AlignHCenter
          text: Qt.formatTime(clock.date, "HH:mm")
          font.family: Theme.fontHeading
          font.pixelSize: 96
          font.weight: 500
        }

        StyledText {
          Layout.alignment: Qt.AlignHCenter
          text: Qt.formatDate(clock.date, "dddd, d MMMM")
          color: Theme.muted
          font.pixelSize: Theme.sizeLarge
        }

        Item {
          Layout.preferredHeight: Theme.barSpacing * 2
        }

        Rectangle {
          Layout.alignment: Qt.AlignHCenter
          Layout.preferredWidth: 260
          implicitHeight: 40
          radius: Theme.barRadius
          color: Theme.surface
          border.width: input.activeFocus ? 2 : 1
          border.color: Lock.error ? Theme.error : (input.activeFocus ? Theme.accent : Theme.border)

          TextInput {
            id: input

            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            horizontalAlignment: TextInput.AlignHCenter
            clip: true

            echoMode: TextInput.Password
            passwordCharacter: "•"
            enabled: !Lock.authenticating
            color: Theme.foreground
            font.family: Theme.fontSans
            font.pixelSize: Theme.sizeNormal
            focus: true

            onAccepted: Lock.submit(text)
            onTextEdited: Lock.error = false

            Component.onCompleted: forceActiveFocus()

            StyledText {
              anchors.centerIn: parent
              visible: input.text === ""
              text: Lock.authenticating ? "Authenticating…"
                : Lock.error ? "Incorrect password" : "Enter password"
              color: Lock.error ? Theme.error : Theme.muted
            }
          }
        }
      }
    }

    // Clear and refocus the field after a rejected attempt
    Connections {
      target: Lock
      function onErrorChanged() {
        if (Lock.error) {
          input.clear();
          input.forceActiveFocus();
        }
      }
    }
  }
}
