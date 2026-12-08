import QtQuick
import Quickshell
import Quickshell.Wayland
import QtQuick.Effects
import qs.config
import qs.components
import qs.services

PanelWindow {
  id: root

  property bool keepOpen: false

  property var popups: []

  readonly property bool held: pinned || keepOpen || popups.some(popup => popup.shown)

  onHeldChanged: {
    if (held) {
      hideTimer.stop();
      revealed = true;
    } else if (!hover.hovered) {
      hideTimer.restart();
    }
  }

  onPinnedChanged: {
    if (pinned) {
      hideTimer.stop();
      revealed = true;
    } else if (!hover.hovered) {
      hideTimer.restart();
    }
  }

  // Pinned per bar: middle-clicking a bar locks only that bar open; the
  // `bars togglePinned` IPC still toggles every bar together.
  readonly property bool pinned: Panels.isPinned(screen?.name, edge)

  property int edge: Edges.Top
  property bool autoHide: true

  property int thickness: Theme.barThickness

  readonly property int size: thickness + Theme.barMargin * 2

  readonly property int shadowRoom: Theme.shadowBlurMax + Theme.shadowOffset

  readonly property int windowStartMargin: Math.max(0, startInset - shadowRoom)
  readonly property int windowEndMargin: Math.max(0, endInset - shadowRoom)

  readonly property int surfaceStart: startInset - windowStartMargin + Theme.barMargin
  readonly property int surfaceEnd: endInset - windowEndMargin + Theme.barMargin

  property int startInset: 0
  property int endInset: 0

  default property alias content: surface.content

  readonly property bool vertical: edge === Edges.Left || edge === Edges.Right
  property bool revealed: !autoHide

  Component.onCompleted: Panels.register(root)
  Component.onDestruction: Panels.unregister(root)

  // How far the surface is pushed off-screen

  Behavior on offset {
    NumberAnimation {
      duration: Theme.revealDuration
      easing.type: Easing.OutCubic
    }
  }

  anchors {
    top: edge !== Edges.Bottom
    bottom: edge !== Edges.Top
    left: edge !== Edges.Right
    right: edge !== Edges.Left
  }

  property real offset: revealed ? 0 : size + shadowRoom

  margins {
    top: vertical ? windowStartMargin : 0
    bottom: vertical ? windowEndMargin : 0
    left: vertical ? 0 : windowStartMargin
    right: vertical ? 0 : windowEndMargin
  }

  implicitWidth: vertical ? size + shadowRoom : 0
  implicitHeight: vertical ? 0 : size + shadowRoom

  // Reserve the bar itself, not the shadow room
  exclusiveZone: autoHide && !pinned ? 0 : size

  color: "transparent"

  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.namespace: "camelia-bar"

  mask: Region {
    item: root.revealed ? surface : trigger
  }

  Item {
    id: trigger

    width: root.vertical ? Theme.triggerSize : parent.width
    height: root.vertical ? parent.height : Theme.triggerSize
    x: root.edge === Edges.Right ? parent.width - width : 0
    y: root.edge === Edges.Bottom ? parent.height - height : 0
  }

  HoverHandler {
    id: hover
    enabled: root.autoHide
    onHoveredChanged: {
      if (hovered) {
        hideTimer.stop();
        root.revealed = true;
      } else if (!root.held) {
        hideTimer.restart();
      }
    }
  }

  TapHandler {
    acceptedButtons: Qt.MiddleButton
    onTapped: Panels.togglePinned(root.screen?.name, root.edge)
  }

  Timer {
    id: hideTimer
    interval: Theme.hideDelay
    onTriggered: root.revealed = false
  }
  Item {
    id: surfaceContainer

    width: root.vertical ? root.thickness : parent.width - root.surfaceStart - root.surfaceEnd
    height: root.vertical ? parent.height - root.surfaceStart - root.surfaceEnd : root.thickness
    x: root.vertical ? (root.edge === Edges.Right ? parent.width - width : 0) : root.surfaceStart
    y: root.vertical ? root.surfaceStart : (root.edge === Edges.Bottom ? parent.height - height : 0)

    transform: Translate {
      x: root.edge === Edges.Left ? -root.offset : root.edge === Edges.Right ? root.offset : 0
      y: root.edge === Edges.Top ? -root.offset : root.edge === Edges.Bottom ? root.offset : 0
    }

    Shadow {
      target: surface
      offsetX: root.vertical ? (root.edge === Edges.Left ? Theme.shadowOffset : -Theme.shadowOffset) : 0
      offsetY: root.vertical ? 0 : (root.edge === Edges.Top ? Theme.shadowOffset : -Theme.shadowOffset)
    }
    BarSurface {
      id: surface

      anchors.fill: parent
      vertical: root.vertical
      attachedEdge: root.edge
    }
  }}
