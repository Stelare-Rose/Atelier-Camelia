pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
  id: root

  property string lightImage: Quickshell.env("HOME") + "/wallpapers/light.jpg"
  property string darkImage: Quickshell.env("HOME") + "/wallpapers/dark.jpg"

  readonly property string current: Theme.dark ? darkImage : lightImage

  onCurrentChanged: apply()

  function apply() {
    if (!ColorScheme.ready)
      return;

    setter.running = false;
    setter.command = [
      "sh", "-c",
      "for i in $(seq 50); do awww query >/dev/null 2>&1 && break; sleep 0.2; done; "
        + "awww img \"$1\" --transition-type grow --transition-duration 1 --transition-fps 60 --transition-step 2",
      "sh", current
    ];
    setter.running = true;
  }

  Connections {
    target: ColorScheme

    function onReadyChanged() {
      root.apply();
    }
  }

  Process {
    id: setter
  }
}

