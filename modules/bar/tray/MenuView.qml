import QtQuick
import Quickshell
import qs.config
import qs.components

// One level of a tray context menu, rendered from a QsMenuHandle. Submenus open
// as flyout cards (nested MenuView in a Loader), flipping/clamping to stay on
// screen. Fixed width so flyout placement is simple.
Rectangle {
  id: root

  // The menu handle to render (SystemTrayItem.menu or a QsMenuEntry submenu)
  required property var menuHandle

  // The owning TrayMenu overlay, used to dismiss the whole chain and to clamp
  required property var overlay

  readonly property int menuWidth: 220

  // Index of the row whose submenu is currently open (-1 = none)
  property int openIndex: -1

  width: menuWidth
  implicitHeight: column.implicitHeight + Theme.barSidePadding * 2
  radius: Theme.barRadius
  color: Theme.background

  QsMenuOpener {
    id: opener
    menu: root.menuHandle
  }

  Shadow {
    target: root
  }

  // Swallow clicks on the card's padding so they don't dismiss the menu
  MouseArea {
    anchors.fill: parent
  }

  Column {
    id: column

    anchors {
      left: parent.left
      right: parent.right
      top: parent.top
      margins: Theme.barSidePadding
    }
    spacing: 2

    Repeater {
      model: opener.children

      delegate: Item {
        id: entry

        required property var modelData
        required property int index

        readonly property bool interactive: !modelData.isSeparator && modelData.enabled
        readonly property bool submenuOpen: root.openIndex === index && modelData.hasChildren

        width: column.width
        implicitHeight: modelData.isSeparator ? 9 : 28

        // Separator
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
          anchors.right: parent.right
          height: 1
          visible: entry.modelData.isSeparator
          color: Theme.border
        }

        // Entry row
        Rectangle {
          anchors.fill: parent
          visible: !entry.modelData.isSeparator
          radius: Theme.workspaceRadius
          color: (rowHover.hovered || entry.submenuOpen) && entry.interactive
            ? Theme.shade(Theme.background, 0.12)
            : "transparent"
          opacity: entry.interactive ? 1 : 0.4

          HoverHandler {
            id: rowHover
            enabled: entry.interactive
            onHoveredChanged: {
              if (!hovered)
                return;
              // Hovering a row opens its submenu, or closes any open one
              root.openIndex = entry.modelData.hasChildren ? entry.index : -1;
            }
          }

          MouseArea {
            anchors.fill: parent
            enabled: entry.interactive
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              if (entry.modelData.hasChildren) {
                root.openIndex = entry.index;
                return;
              }
              entry.modelData.triggered();
              root.overlay.dismiss();
            }
          }

          Row {
            anchors {
              left: parent.left
              right: parent.right
              verticalCenter: parent.verticalCenter
              leftMargin: 8
              rightMargin: 8
            }
            spacing: 8

            // Check / radio indicator
            StyledText {
              anchors.verticalCenter: parent.verticalCenter
              isMono: true
              visible: entry.modelData.buttonType !== QsMenuButtonType.None
              color: Theme.accent
              text: {
                const checked = entry.modelData.checkState === Qt.Checked;
                if (entry.modelData.buttonType === QsMenuButtonType.RadioButton)
                  return checked ? "\u{F043E}" : "\u{F043D}"; // radiobox marked/blank
                return checked ? "\u{F0132}" : "\u{F0131}";    // checkbox marked/blank
              }
            }

            Image {
              anchors.verticalCenter: parent.verticalCenter
              visible: source.toString() !== ""
              source: entry.modelData.icon ?? ""
              sourceSize.width: Theme.workspaceIconSize
              sourceSize.height: Theme.workspaceIconSize
              width: Theme.workspaceIconSize
              height: Theme.workspaceIconSize
              fillMode: Image.PreserveAspectFit
            }

            StyledText {
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - (chevron.visible ? chevron.width + parent.spacing : 0)
              text: entry.modelData.text ?? ""
              elide: Text.ElideRight
            }
          }

          // Submenu chevron
          StyledText {
            id: chevron
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 6
            isMono: true
            visible: entry.modelData.hasChildren
            text: "\u{F0142}" // chevron_right
            color: Theme.muted
          }
        }

        // Submenu flyout. Loaded by URL rather than a direct `MenuView {}` so the
        // file doesn't reference its own type at compile time (which would be a
        // cyclic dependency); the recursion is resolved at runtime instead.
        Loader {
          id: submenu

          visible: item !== null

          // Absolute position of this row's right/top within the overlay window
          readonly property point rightTop: entry.mapToItem(null, entry.width, 0)
          readonly property point leftTop: entry.mapToItem(null, 0, 0)

          Connections {
            target: entry
            function onSubmenuOpenChanged() {
              if (entry.submenuOpen)
                submenu.setSource(Qt.resolvedUrl("MenuView.qml"), {
                  menuHandle: entry.modelData,
                  overlay: root.overlay
                });
              else
                submenu.source = "";
            }
          }

          // Flip left if opening right would overflow the screen
          x: {
            if (!item)
              return entry.width + Theme.barMargin;
            const overflowRight = rightTop.x + Theme.barMargin + item.width > root.overlay.width;
            return overflowRight ? -item.width - Theme.barMargin : entry.width + Theme.barMargin;
          }

          // Align to the row, clamped so the submenu stays above the bar
          y: {
            if (!item)
              return 0;
            const maxTop = root.overlay.height - root.overlay.barSize - Theme.barMargin - item.height;
            const clampedTop = Math.max(Theme.barMargin, Math.min(leftTop.y, maxTop));
            return clampedTop - leftTop.y;
          }
        }
      }
    }
  }
}
