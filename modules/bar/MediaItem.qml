import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.bar.media

Row {
  id: root

  readonly property var player: Media.active
  readonly property bool available: Media.available
  readonly property alias popup: popup

  // Cap so a long title can't shove the rest of the bar around
  property int maxTitleWidth: 220

  spacing: Theme.barSpacing

  HoverHandler {
    id: hover
  }

  // Play/pause toggle, or a muted music glyph when nothing is playing
  StyledText {
    anchors.verticalCenter: parent.verticalCenter
    isMono: true
    text: !root.available ? "\u{F0387}" // music
      : root.player.isPlaying ? "\u{F03E4}" // pause
      : "\u{F040A}" // play
    color: root.available ? Theme.accent : Theme.muted

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      enabled: root.player?.canTogglePlaying ?? false
      onClicked: root.player?.togglePlaying()
    }
  }

  StyledText {
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, root.maxTitleWidth)
    elide: Text.ElideRight
    color: root.available ? Theme.foreground : Theme.muted
    text: {
      if (!root.available)
        return "No media playing";
      const title = root.player.trackTitle ?? "";
      const artist = root.player.trackArtist ?? "";
      return artist !== "" ? title + " — " + artist : title;
    }
  }

  MediaPopup {
    id: popup

    anchorItem: root
    triggerHovered: hover.hovered
  }
}
