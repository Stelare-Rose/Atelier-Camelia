import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

// A card that drops out from a widget in a bar. It figures out which edge its
// bar is docked to and positions itself accordingly: dropping down from a top
// bar, rising from a bottom bar, or sliding out sideways from a left/right bar.
// Opens while the widget (triggerHovered) or the card itself is hovered,
// and closes shortly after both are left. Put the content inside it;
// the card sizes itself to fit.
PanelWindow {
  id: root

  // Where the card lines up with the anchor widget along the bar.
  // Auto picks the inward direction based on which half of the bar the widget is on.
  enum Align { Start, Center, End, Auto }

  required property Item anchorItem
  property bool triggerHovered: false
  property int padding: Theme.barSidePadding * 2
  property int align: BarPopup.Align.Auto

  default property alias content: contentArea.data

  property bool open: false
  readonly property bool hovered: popupHover.hovered

  // Set while something in the popup needs typing input (e.g. PercentInput)
  property bool keyboardGrabbed: false

  // True while open, and for the length of the fade-out after closing
  readonly property bool shown: open || fadeTimer.running

  readonly property int shadowRoom: Theme.shadowBlurMax + Theme.shadowOffset
  readonly property var barWindow: anchorItem.QsWindow.window
  readonly property bool wantsOpen: triggerHovered || hovered || keyboardGrabbed

  // The bar's docked edge drives every direction decision below
  readonly property int edge: barWindow?.edge ?? Edges.Top
  readonly property bool vertical: edge === Edges.Left || edge === Edges.Right

  // mapToItem() isn't reactive, so the anchor rect is recomputed when the anchor moves or resizes
  property rect anchorRect: Qt.rect(0, 0, 0, 0)

  // Extent available/used along the bar (parallel axis)
  readonly property real axisStart: vertical ? anchorRect.y : anchorRect.x
  readonly property real axisLength: vertical ? anchorRect.height : anchorRect.width
  readonly property real cardLength: vertical ? card.height : card.width
  readonly property real screenLength: vertical ? (barWindow?.height ?? 0) : (barWindow?.width ?? 0)

  readonly property int resolvedAlign: {
    if (align !== BarPopup.Align.Auto)
      return align;
    return (axisStart + axisLength / 2) > screenLength / 2 ? BarPopup.Align.End : BarPopup.Align.Start;
  }

  // The card's leading screen coordinate along the bar, before clamping
  readonly property real desiredPos: {
    switch (resolvedAlign) {
      case BarPopup.Align.End: return axisStart + axisLength - cardLength;
      case BarPopup.Align.Center: return axisStart + axisLength / 2 - cardLength / 2;
      default: return axisStart; // Start
    }
  }

  // Keep the whole card on-screen even for widgets near the far end
  readonly property real pos: Math.max(Theme.barMargin,
    Math.min(desiredPos, screenLength - Theme.barMargin - cardLength))

  // Flush against the inner edge of the bar
  readonly property real perpMargin: (barWindow?.size ?? 0) - shadowRoom
  readonly property real parallelMargin: pos - shadowRoom

  // Far edge of the card along the perpendicular axis, for things that stack past it
  readonly property real bottom: perpMargin + shadowRoom + card.height

  function updateAnchor() {
    const point = anchorItem.mapToItem(null, 0, 0);
    anchorRect = Qt.rect(point.x, point.y, anchorItem.width, anchorItem.height);
  }

  function grabKeyboard() {
    keyboardGrabbed = true;
  }

  function releaseKeyboard() {
    keyboardGrabbed = false;
  }

  screen: barWindow?.screen ?? null

  // Perpendicular edge = the bar's edge; parallel axis always anchored at its start
  // (left/top) and positioned via the clamped margin, so alignment is just maths.
  anchors {
    top: edge === Edges.Top || vertical
    bottom: edge === Edges.Bottom
    left: edge === Edges.Left || !vertical
    right: edge === Edges.Right
  }

  margins {
    top: vertical ? parallelMargin : (edge === Edges.Top ? perpMargin : 0)
    bottom: edge === Edges.Bottom ? perpMargin : 0
    left: vertical ? (edge === Edges.Left ? perpMargin : 0) : parallelMargin
    right: edge === Edges.Right ? perpMargin : 0
  }

  implicitWidth: card.width + shadowRoom * 2
  implicitHeight: card.height + shadowRoom * 2
  color: "transparent"
  visible: shown

  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.namespace: "stelare-popup"
  WlrLayershell.keyboardFocus: keyboardGrabbed ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  mask: open ? cardRegion : emptyRegion

  onWantsOpenChanged: {
    if (wantsOpen) {
      closeTimer.stop();
      open = true;
    } else {
      closeTimer.restart();
    }
  }

  onOpenChanged: {
    if (open) {
      fadeTimer.stop();
      updateAnchor();
    } else {
      fadeTimer.restart();
      releaseKeyboard();
    }
  }

  // Register with the bar so it stays open while this popup is shown.
  // barWindow is null for a moment at startup, so this runs when it's set.
  onBarWindowChanged: {
    if (barWindow && !barWindow.popups.includes(root))
      barWindow.popups = barWindow.popups.concat([root]);
  }

  Component.onCompleted: updateAnchor()

  Component.onDestruction: {
    if (barWindow)
      barWindow.popups = barWindow.popups.filter(popup => popup !== root);
  }

  Connections {
    target: root.anchorItem

    function onXChanged() { root.updateAnchor(); }
    function onYChanged() { root.updateAnchor(); }
    function onWidthChanged() { root.updateAnchor(); }
    function onHeightChanged() { root.updateAnchor(); }
  }

  Timer {
    id: closeTimer
    interval: Theme.hideDelay
    onTriggered: root.open = false
  }

  Timer {
    id: fadeTimer
    interval: Theme.revealDuration
  }

  Region {
    id: cardRegion
    item: card
  }

  Region {
    id: emptyRegion
  }

  Item {
    id: panel

    x: root.shadowRoom
    y: root.shadowRoom
    width: card.width
    height: card.height

    opacity: root.open ? 1 : 0

    Behavior on opacity {
      NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic }
    }

    // Emerge from under the bar: the offset points back toward the bar's edge
    transform: Translate {
      x: root.open ? 0 : (root.edge === Edges.Left ? -8 : root.edge === Edges.Right ? 8 : 0)
      y: root.open ? 0 : (root.edge === Edges.Top ? -8 : root.edge === Edges.Bottom ? 8 : 0)

      Behavior on x {
        NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic }
      }
      Behavior on y {
        NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic }
      }
    }

    Shadow {
      target: card
    }

    Rectangle {
      id: card

      width: contentArea.width + root.padding * 2
      height: contentArea.height + root.padding * 2
      radius: Theme.barRadius
      color: Theme.background

      HoverHandler {
        id: popupHover
      }

      Item {
        id: contentArea

        x: root.padding
        y: root.padding
        width: childrenRect.width
        height: childrenRect.height
      }
    }
  }
}
