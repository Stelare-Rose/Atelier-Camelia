pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Picks the "active" MPRIS player the bar widget controls. Named Media to avoid
// colliding with the Mpris singleton.
Singleton {
  id: root

  readonly property var players: Mpris.players ? Mpris.players.values : []

  // Player chosen in the popup selector; falls back automatically below
  property var selected: null

  readonly property var active: {
    if (selected && players.includes(selected))
      return selected;
    return players.find(player => player.isPlaying) ?? (players.length > 0 ? players[0] : null);
  }

  readonly property bool available: active !== null

  function select(player) {
    selected = player;
  }
}
