import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

BarPopup {
  id: root

  readonly property var player: Media.active

  // Run the visualizer only while the popup is open on a playing track
  function updateCava() {
    Cava.active = root.open && (root.player?.isPlaying ?? false);
  }

  onPlayerChanged: updateCava()

  Connections {
    target: root
    function onOpenChanged() { root.updateCava(); }
  }

  Connections {
    target: root.player
    function onIsPlayingChanged() { root.updateCava(); }
  }

  ColumnLayout {
    width: 320
    spacing: Theme.barSpacing

    // Empty state
    StyledText {
      Layout.fillWidth: true
      visible: root.player === null
      text: "No media playing"
      color: Theme.muted
    }

    // Header: album art + metadata
    RowLayout {
      Layout.fillWidth: true
      visible: root.player !== null
      spacing: Theme.barSpacing

      Rectangle {
        implicitWidth: 56
        implicitHeight: 56
        radius: Theme.workspaceRadius
        color: Theme.surfaceAlt
        clip: true

        Image {
          id: art
          anchors.fill: parent
          source: root.player?.trackArtUrl ?? ""
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          visible: status === Image.Ready
        }

        WindowIcon {
          anchors.centerIn: parent
          visible: art.status !== Image.Ready
          appId: root.player?.desktopEntry ?? ""
          implicitSize: 28
        }
      }

      ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        StyledText {
          Layout.fillWidth: true
          text: root.player?.trackTitle ?? ""
          font.bold: true
          elide: Text.ElideRight
        }

        StyledText {
          Layout.fillWidth: true
          visible: text !== ""
          text: root.player?.trackArtist ?? ""
          color: Theme.muted
          elide: Text.ElideRight
        }

        StyledText {
          Layout.fillWidth: true
          visible: text !== ""
          text: root.player?.trackAlbum ?? ""
          color: Theme.muted
          font.pixelSize: Theme.sizeSmall
          elide: Text.ElideRight
        }
      }
    }

    // Audio visualizer (cava) in place of a seek bar
    Visualizer {
      Layout.fillWidth: true
      visible: root.player?.isPlaying ?? false
    }

    // Transport controls
    RowLayout {
      Layout.fillWidth: true
      visible: root.player !== null
      spacing: Theme.barSpacing

      Item { Layout.fillWidth: true }

      StyledText {
        isMono: true
        text: "\u{F04AE}" // skip_previous
        font.pixelSize: Theme.sizeLarge
        opacity: (root.player?.canGoPrevious ?? false) ? 1 : 0.4

        MouseArea {
          anchors.fill: parent
          enabled: root.player?.canGoPrevious ?? false
          cursorShape: Qt.PointingHandCursor
          onClicked: root.player?.previous()
        }
      }

      StyledText {
        isMono: true
        text: root.player?.isPlaying ? "\u{F03E4}" : "\u{F040A}" // pause / play
        color: Theme.accent
        font.pixelSize: Theme.sizeLarge + 4

        MouseArea {
          anchors.fill: parent
          enabled: root.player?.canTogglePlaying ?? false
          cursorShape: Qt.PointingHandCursor
          onClicked: root.player?.togglePlaying()
        }
      }

      StyledText {
        isMono: true
        text: "\u{F04AD}" // skip_next
        font.pixelSize: Theme.sizeLarge
        opacity: (root.player?.canGoNext ?? false) ? 1 : 0.4

        MouseArea {
          anchors.fill: parent
          enabled: root.player?.canGoNext ?? false
          cursorShape: Qt.PointingHandCursor
          onClicked: root.player?.next()
        }
      }

      Item { Layout.fillWidth: true }
    }

    // Player selector when more than one is active
    StyledTabBar {
      id: picker
      Layout.fillWidth: true
      visible: Media.players.length > 1
      tabs: Media.players.map(player => player.identity)

      Component.onCompleted: currentIndex = Math.max(0, Media.players.indexOf(Media.active))
      onCurrentIndexChanged: {
        if (Media.players[currentIndex])
          Media.select(Media.players[currentIndex]);
      }
    }
  }
}
