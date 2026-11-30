import QtQuick
import Quickshell
import qs.config

// A single-line text field for use inside a BarPopup. Clicking it asks the
// popup window for the keyboard (same grab dance as PercentInput); Enter emits
// accepted(), Escape cancels. Set echoMode: TextInput.Password to mask input.
Rectangle {
  id: root

  property alias text: input.text
  property alias echoMode: input.echoMode
  property string placeholder: ""

  signal accepted(string text)

  // The popup window this field lives in; asked for the keyboard while editing
  readonly property var popupWindow: QsWindow.window

  function clear() {
    input.text = "";
  }

  implicitHeight: 28
  radius: Theme.workspaceRadius
  color: Theme.surface
  border.width: input.activeFocus ? 1 : 0
  border.color: Theme.accent

  TextInput {
    id: input

    anchors.fill: parent
    anchors.leftMargin: 8
    anchors.rightMargin: 8
    verticalAlignment: TextInput.AlignVCenter
    clip: true

    color: Theme.foreground
    font.family: Theme.fontSans
    font.pixelSize: Theme.sizeNormal
    selectByMouse: true
    passwordCharacter: "•"

    onActiveFocusChanged: {
      if (!activeFocus && root.popupWindow && "keyboardGrabbed" in root.popupWindow)
        root.popupWindow.keyboardGrabbed = false;
    }

    onAccepted: {
      root.accepted(text);
      focus = false;
    }

    Keys.onEscapePressed: focus = false

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      visible: input.text === "" && !input.activeFocus
      text: root.placeholder
      color: Theme.muted
    }

    TapHandler {
      onPressedChanged: {
        if (!pressed)
          return;

        if (root.popupWindow && "keyboardGrabbed" in root.popupWindow)
          root.popupWindow.keyboardGrabbed = true;
        else
          console.warn("StyledTextField: window has no keyboardGrabbed property:", root.popupWindow);

        input.forceActiveFocus();
      }
    }
  }
}
