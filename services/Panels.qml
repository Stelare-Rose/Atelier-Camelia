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

  // Keys ("<screen>:<edge>") of bars pinned open. Keyed by screen as well as
  // edge, so middle-clicking a bar locks only that bar, not its twins on other
  // monitors.
  property var pinned: []

  function _key(screenName, edge) {
    return screenName + ":" + edge;
  }

  function isPinned(screenName, edge) {
    return pinned.includes(_key(screenName, edge));
  }

  function togglePinned(screenName, edge) {
    const key = _key(screenName, edge);
    pinned = pinned.includes(key) ? pinned.filter(k => k !== key) : pinned.concat([key]);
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
      // No bar from IPC: toggle every bar on every screen together
      root.pinned = root.pinned.length ? [] : root.bars.map(bar => root._key(bar.screen?.name, bar.edge));
    }
  }
}
