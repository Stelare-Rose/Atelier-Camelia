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

  // Global pin: while true, no bar auto-hides
  property bool pinned: false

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
      root.pinned = !root.pinned;
    }
  }
}
