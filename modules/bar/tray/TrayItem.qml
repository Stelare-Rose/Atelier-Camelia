import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.config
import qs.components

// A single tray icon. Left-click activates the app (or opens the menu if that's
// all it offers), middle-click runs the secondary action, scroll forwards to the
// app, and right-click opens the themed context menu.
Item {
  id: root

  required property var modelData

  // The shared TrayMenu overlay this item opens
  required property var menu

  readonly property bool attention: modelData.status === Status.NeedsAttention

  implicitWidth: Theme.barThickness - Theme.barSidePadding * 2
  implicitHeight: implicitWidth

  function openMenu() {
    if (modelData.hasMenu && modelData.menu)
      root.menu.openMenu(modelData.menu, root);
  }

  Rectangle {
    anchors.fill: parent
    radius: Theme.workspaceRadius
    color: {
      if (root.attention)
        return Theme.shade(Theme.warning, 0.0);
      return hover.hovered ? Theme.shade(Theme.background, 0.12) : "transparent";
    }
    opacity: root.attention ? 0.25 : 1
  }

  HoverHandler {
    id: hover
  }

  Image {
    id: icon

    anchors.centerIn: parent
    width: Theme.workspaceIconSize
    height: Theme.workspaceIconSize
    sourceSize.width: width
    sourceSize.height: height
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    visible: status === Image.Ready
    source: root.modelData.icon ?? ""
  }

  // Fallback when the app provides no usable icon
  StyledText {
    anchors.centerIn: parent
    visible: icon.status !== Image.Ready
    isMono: true
    text: "\u{F0AE2}" // generic application glyph
    color: root.attention ? Theme.warning : Theme.accentFor(root.modelData.id ?? "")
    font.pixelSize: Theme.workspaceIconSize
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: mouse => {
      if (mouse.button === Qt.LeftButton) {
        if (root.modelData.onlyMenu)
          root.openMenu();
        else
          root.modelData.activate();
      } else if (mouse.button === Qt.MiddleButton) {
        root.modelData.secondaryActivate();
      } else if (mouse.button === Qt.RightButton) {
        root.openMenu();
      }
    }
  }

  WheelHandler {
    onWheel: event => root.modelData.scroll(event.angleDelta.y, false)
  }
}
