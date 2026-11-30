import QtQuick
import qs.config
import qs.components
import qs.services

StyledText {
  isMono: true
  text: Notifications.muted ? "\u{F009B}" : "\u{F009A}" // nf-md-bell_off / nf-md-bell
  color: Notifications.muted ? Theme.muted : Theme.accent

  TapHandler {
    cursorShape: Qt.PointingHandCursor
    onTapped: Notifications.toggleMute()
  }
}
