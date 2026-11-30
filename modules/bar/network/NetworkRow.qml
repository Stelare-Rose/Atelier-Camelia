import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// One access point: signal, name, lock/active markers, and the connect flow.
// Clicking connects (open/known) or reveals a password field (secured + unknown);
// an active network disconnects, and known networks can be forgotten on hover.
Rectangle {
  id: root

  required property var network
  property bool expanded: false

  readonly property bool busy: Network.connecting === network.ssid

  function strengthGlyph(signal) {
    if (signal >= 75) return "\u{F0928}"; // wifi_strength_4
    if (signal >= 50) return "\u{F0925}"; // wifi_strength_3
    if (signal >= 25) return "\u{F0922}"; // wifi_strength_2
    return "\u{F091F}";                    // wifi_strength_1
  }

  function activate() {
    if (network.active) {
      Network.disconnect();
    } else if (network.known || !network.secured) {
      Network.connect(network.ssid);
    } else {
      expanded = !expanded;
    }
  }

  implicitHeight: column.implicitHeight + 12
  radius: Theme.workspaceRadius
  color: rowHover.hovered ? Theme.shade(Theme.surface, 0.15) : Theme.surface

  HoverHandler {
    id: rowHover
  }

  // A failed attempt (wrong/missing saved password, or a stale profile) re-opens
  // the password field so it can be re-entered without digging into nmcli.
  Connections {
    target: Network

    function onLastErrorSsidChanged() {
      if (Network.lastErrorSsid === root.network.ssid)
        root.expanded = true;
    }
  }

  // Behind the content, so clicks on the name/icons fall through here while the
  // password field and forget button keep their own clicks.
  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.activate()
  }

  ColumnLayout {
    id: column

    anchors {
      left: parent.left
      right: parent.right
      top: parent.top
      margins: 6
    }
    spacing: 6

    RowLayout {
      Layout.fillWidth: true
      spacing: 8

      StyledText {
        isMono: true
        text: root.strengthGlyph(root.network.signal)
        color: root.network.active ? Theme.accent : Theme.foreground
      }

      StyledText {
        Layout.fillWidth: true
        text: root.network.ssid
        font.family: Theme.fontHeading
        font.weight: root.network.active ? 600 : 400
        elide: Text.ElideRight
      }

      StyledText {
        visible: root.network.secured
        isMono: true
        text: "\u{F033E}" // nf-md-lock
        color: Theme.muted
        font.pixelSize: Theme.sizeSmall
      }

      StyledText {
        visible: root.busy
        text: "…"
        color: Theme.muted
      }

      StyledText {
        visible: root.network.active && !root.busy
        isMono: true
        text: "\u{F012C}" // nf-md-check
        color: Theme.success
      }

      StyledText {
        visible: root.network.known && rowHover.hovered
        isMono: true
        text: "\u{F01B4}" // nf-md-delete
        color: forgetArea.containsMouse ? Theme.error : Theme.muted

        MouseArea {
          id: forgetArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Network.forget(root.network.ssid)
        }
      }
    }

    StyledTextField {
      id: password

      Layout.fillWidth: true
      visible: root.expanded
      echoMode: TextInput.Password
      placeholder: "Password"

      onAccepted: text => {
        Network.connectWithPassword(root.network.ssid, text);
        root.expanded = false;
        password.clear();
      }
    }
  }
}
