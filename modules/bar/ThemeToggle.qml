import QtQuick
import qs.config
import qs.components
import qs.services

StyledText {
  isMono: true
  text: ColorScheme.dark ? "\u{F0594}" : "\u{F05A8}"
  color: Theme.accent

  TapHandler {
    cursorShape: Qt.PointingHandCursor
    onTapped: ColorScheme.toggle()
  }
}
