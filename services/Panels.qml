pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Registry of live bars, so notifications and future panels can find a bar
// (e.g. "the top bar on this screen") without being handed it by shell.qml.
Singleton {
  id: root

  // Every Bar currently on screen; bars add/remove themselves on load/destruction
  property var bars: []

  // Bitmask of edges (Edges.Top/Bottom/Left/Right) whose bars are pinned open.
  // Pinning is per-edge so middle-clicking a bar locks only that bar.
  property int pinnedEdges: 0

  function isPinned(edge) {
    return (pinnedEdges & edge) !== 0;
  }

  function togglePinned(edge) {
    pinnedEdges = pinnedEdges & edge ? pinnedEdges & ~edge : pinnedEdges | edge;
  }

  function register(bar) {
    if (!bars.includes(bar))
      bars = bars.concat([bar]);
  }

  function unregister(bar) {
    bars = bars.filter(item => item !== bar);
  }

  function barOn(screenName, edge) {
    return bars.find(bar => bar.screen?.name === screenName && bar.edge === edge) ?? null;
  }

  function topBarOn(screenName) {
    return barOn(screenName, Edges.Top);
  }

  IpcHandler {
    target: "bars"

    function togglePinned(): void {
      // No edge from IPC: toggle all registered edges together
      const edges = root.bars.reduce((mask, bar) => mask | bar.edge, 0);
      root.pinnedEdges = root.pinnedEdges ? 0 : edges;
    }
  }
}
