import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

PanelWindow {
  id: root

  required property ShellScreen targetScreen

  property real topExclude: 0
  property real bottomExclude: 0

  readonly property string capturePrefix: "/tmp/camelia-transition-" + targetScreen.name
  property string capturePath: ""

  screen: targetScreen
  visible: true

  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }

  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "camelia-transition"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  mask: Region {}

  Connections {
    target: ThemeTransition

    function onPhaseChanged() {
      switch (ThemeTransition.phase) {
      case "capturing":
        reveal.stop();
        snapshot.radius = 100000;
        root.capturePath = root.capturePrefix + "-" + Date.now() + ".ppm";
        grim.running = true;
        break;
      case "covering":
        snapshot.radius = 0;
        break;
      case "fading":
        reveal.start();
        break;
      case "idle":
        snapshot.radius = 100000;
        snapshot.source = "";
        cleanup.running = true;
        break;
      }
    }
  }

  Process {
    id: grim

    command: [
      "sh", "-c",
      "rm -f \"$1\"-*.ppm; grim -t ppm -o \"$2\" \"$3\"",
      "sh", root.capturePrefix, root.targetScreen.name, root.capturePath
    ]

    onExited: code => {
      if (code === 0)
        snapshot.source = "file://" + root.capturePath;
      else
        ThemeTransition.reportReady();
    }
  }

  Process {
    id: cleanup
    command: ["rm", "-f", root.capturePath]
  }

  Image {
    id: snapshot

    property real radius: 100000
    readonly property real feather: 160
    readonly property point origin: ThemeTransition.origin.x < 0 ? Qt.point(width, 0) : ThemeTransition.origin
    readonly property real maxRadius: Math.hypot(
      Math.max(origin.x, width - origin.x),
      Math.max(origin.y, height - origin.y)
    ) + feather

    anchors.fill: parent
    asynchronous: true
    cache: false
    fillMode: Image.Stretch

    layer.enabled: true
    layer.effect: MultiEffect {
      autoPaddingEnabled: false
      maskEnabled: true
      maskInverted: true
      maskSource: mask
    }

    onStatusChanged: {
      if (status === Image.Ready && ThemeTransition.phase === "capturing")
        ThemeTransition.reportReady();
    }

    Item {
      id: mask

      anchors.fill: parent
      visible: false
      layer.enabled: true

      Shape {
        anchors.fill: parent

        ShapePath {
          strokeColor: "transparent"

          fillGradient: RadialGradient {
            centerX: snapshot.origin.x
            centerY: snapshot.origin.y
            centerRadius: Math.max(snapshot.radius, 1)
            focalX: snapshot.origin.x
            focalY: snapshot.origin.y

            GradientStop { position: 0; color: "black" }
            GradientStop { position: Math.max(0, 1 - snapshot.feather / Math.max(snapshot.radius, 1)); color: "black" }
            GradientStop { position: 1; color: "transparent" }
          }

          startX: 0
          startY: 0
          PathLine { x: snapshot.width; y: 0 }
          PathLine { x: snapshot.width; y: snapshot.height }
          PathLine { x: 0; y: snapshot.height }
          PathLine { x: 0; y: 0 }
        }
      }

      Rectangle {
        width: parent.width
        height: root.topExclude
        color: "black"
      }

      Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: root.bottomExclude
        color: "black"
      }
    }

    NumberAnimation {
      id: reveal
      target: snapshot
      property: "radius"
      from: 0
      to: snapshot.maxRadius
      duration: ThemeTransition.fadeDuration
      easing.type: Easing.InOutCubic
    }
  }
}
