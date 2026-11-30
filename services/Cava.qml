pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Audio spectrum via cava's raw stdout. Only runs while something wants it
// (active), so there's no background audio capture.
Singleton {
  id: root

  readonly property int bars: 24

  // Latest frame: `bars` values, each normalised 0..1
  property var values: []

  // Set by a consumer (the media popup) while it wants the visualizer
  property bool active: false

  readonly property string configPath: Qt.resolvedUrl("cava.conf").toString().replace("file://", "")

  function _rest() {
    const zeros = [];
    for (let i = 0; i < bars; i++)
      zeros.push(0);
    values = zeros;
  }

  Component.onCompleted: _rest()

  // Fall back to rest when stopped so the bars settle instead of freezing
  onActiveChanged: {
    if (!active)
      _rest();
  }

  Process {
    running: root.active
    command: ["cava", "-p", root.configPath]

    stdout: SplitParser {
      onRead: line => {
        const parts = line.split(";");
        const next = [];
        for (let i = 0; i < root.bars; i++)
          next.push((Number(parts[i]) || 0) / 1000);
        root.values = next;
      }
    }

    onExited: (code, status) => root._rest()
  }
}
