pragma Singleton

import QtQuick
import Quickshell

Singleton {
  id: root

  property string phase: "idle"
  property int holdDelay: 400
  property int fadeDuration: 800
  property point origin: Qt.point(-1, -1)

  property var _action: null
  property int _ready: 0
  property var _pending: null

  function run(action) {
    if (phase !== "idle") {
      _pending = action;
      return;
    }

    _action = action;
    _ready = 0;
    phase = "capturing";
    captureTimeout.restart();
  }

  function reportReady() {
    if (phase !== "capturing")
      return;

    _ready++;
    if (_ready >= Quickshell.screens.length)
      _cover();
  }

  function _cover() {
    captureTimeout.stop();
    phase = "covering";

    if (_action)
      _action();
    _action = null;

    holdTimer.restart();
  }

  Timer {
    id: captureTimeout
    interval: 1000
    onTriggered: root._cover()
  }

  Timer {
    id: holdTimer
    interval: root.holdDelay
    onTriggered: {
      root.phase = "fading";
      fadeTimer.restart();
    }
  }

  Timer {
    id: fadeTimer
    interval: root.fadeDuration
    onTriggered: {
      root.phase = "idle";

      if (root._pending) {
        const next = root._pending;
        root._pending = null;
        root.run(next);
      }
    }
  }
}
