import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

// Full-screen transparent overlay that hosts a tray item's context menu.
// One per screen, shared by every TrayItem. Using a single screen-filling window
// makes outside-click dismissal trivial and lets submenu flyouts sit anywhere.
PanelWindow {
  id: root

  // Menu currently shown (a QsMenuHandle), null when closed
  property var menuHandle: null

  // Bottom bar this menu belongs to; held open while the menu is up
  property var barWindow: null

  // Tray item's rect in screen coords, so the card opens above it
  property rect anchorRect: Qt.rect(0, 0, 0, 0)

  readonly property int barSize: barWindow?.size ?? Theme.barSize
  readonly property bool open: menuHandle !== null

  function openMenu(handle, item) {
    const point = item.mapToItem(null, 0, 0);
    anchorRect = Qt.rect(point.x, point.y, item.width, item.height);
    barWindow = item.QsWindow.window;
    if (barWindow)
      barWindow.keepOpen = true;
    menuHandle = handle;
  }

  function dismiss() {
    menuHandle = null;
    if (barWindow)
      barWindow.keepOpen = false;
    barWindow = null;
  }

  screen: barWindow?.screen ?? null

  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }

  color: "transparent"
  visible: open
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "camelia-tray-menu"

  // Clicking anywhere outside the menu dismisses it
  MouseArea {
    anchors.fill: parent
    onClicked: root.dismiss()
  }

  Loader {
    id: rootMenu

    active: root.open
    visible: active

    sourceComponent: Component {
      MenuView {
        menuHandle: root.menuHandle
        overlay: root
      }
    }

    opacity: root.open ? 1 : 0
    Behavior on opacity {
      NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic }
    }

    x: item
      ? Math.max(Theme.barMargin, Math.min(root.anchorRect.x, root.width - Theme.barMargin - item.width))
      : 0
    y: item
      ? Math.max(Theme.barMargin, root.height - root.barSize - Theme.barMargin - item.height)
      : 0

    transform: Translate {
      y: root.open ? 0 : 8
      Behavior on y {
        NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic }
      }
    }
  }
}
