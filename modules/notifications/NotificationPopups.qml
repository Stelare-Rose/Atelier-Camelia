import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

PanelWindow {
  id: root

  // Top bar on this screen, found via the registry (no manual wiring from shell.qml)
  readonly property var topBar: Panels.topBarOn(screen?.name ?? "")

  // Popups the notifications stack below while they're open
  readonly property var popups: topBar?.popups ?? []

  readonly property int shadowRoom: Theme.shadowBlurMax + Theme.shadowOffset

  // Visible bottom edge of the top bar. offset is animated, so this follows the slide.
  readonly property real barBottom: topBar ? Math.max(0, topBar.thickness - topBar.offset) : 0

  // Lowest bottom edge of any open popup, animated so the notifications glide around it
  property real popupBottom: {
    let bottom = 0;
    for (const popup of popups) {
      if (popup.open)
        bottom = Math.max(bottom, popup.bottom);
    }
    return bottom;
  }

  readonly property real listTop: Math.max(barBottom, popupBottom) + Theme.barMargin

  Behavior on popupBottom {
    NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic }
  }

  anchors {
    top: true
    right: true
    bottom: true
  }

  implicitWidth: Theme.notificationWidth + shadowRoom + Theme.barMargin
  color: "transparent"

  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "camelia-notifications"

  // Only the notifications take input, not the empty column
  mask: Region {
    item: list
  }

  ListView {
    id: list

    x: root.shadowRoom
    y: root.listTop
    width: Theme.notificationWidth
    height: contentHeight
    spacing: Theme.notificationSpacing
    interactive: false

    // ScriptModel turns the plain array into a model with proper add/remove
    // events, so the transitions below can animate
    model: ScriptModel {
      values: Notifications.popups
    }

    delegate: NotificationCard {
      required property var modelData

      notification: modelData
      width: list.width
    }

    add: Transition {
      NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.revealDuration }
      NumberAnimation { property: "x"; from: 40; to: 0; duration: Theme.revealDuration; easing.type: Easing.OutCubic }
    }

    remove: Transition {
      NumberAnimation { property: "opacity"; to: 0; duration: Theme.revealDuration }
      NumberAnimation { property: "x"; to: 40; duration: Theme.revealDuration; easing.type: Easing.InCubic }
    }

    displaced: Transition {
      NumberAnimation { property: "y"; duration: Theme.revealDuration; easing.type: Easing.OutCubic }
      NumberAnimation { property: "opacity"; to: 1; duration: Theme.revealDuration }
      NumberAnimation { property: "x"; to: 0; duration: Theme.revealDuration; easing.type: Easing.OutCubic }
    }
  }
}
