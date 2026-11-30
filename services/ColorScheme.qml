pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
  id: root

  property bool ready: false
  readonly property string schemeKey: "/org/gnome/desktop/interface/color-scheme"
  readonly property string gtkThemeKey: "/org/gnome/desktop/interface/gtk-theme"
  readonly property string stateFile: Quickshell.env("HOME") + "/.cache/camelia/color-scheme"

  readonly property bool dark: Theme.dark

  onDarkChanged: _publish()

  function setDark(value) {
    Quickshell.execDetached(["dconf", "write", schemeKey, value ? "'prefer-dark'" : "'prefer-light'"]);
    Quickshell.execDetached(["dconf", "write", gtkThemeKey, value ? "'adw-gtk3-dark'" : "'adw-gtk3'"]);
  }

  function toggle() {
    ThemeTransition.run(() => setDark(!Theme.dark));
  }

  function _apply(value) {
    if (value.includes("prefer-dark"))
      Theme.dark = true;
    else if (value.includes("prefer-light") || value.includes("default"))
      Theme.dark = false;
  }

  function _publish() {
    const mode = dark ? "dark" : "light";

    Quickshell.execDetached(["pkill", "-USR1", "-x", "nvim"]);
    Quickshell.execDetached(["tmux", "source-file", Quickshell.env("HOME") + "/.config/tmux/" + mode + ".conf"]);
    Quickshell.execDetached([
      "sh", "-c",
      "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"",
      "sh", stateFile, mode
    ]);
  }

  Process {
    running: true
    command: ["dconf", "read", root.schemeKey]
    stdout: StdioCollector {
      onStreamFinished: {
        root._apply(text);
        root._publish();
        root.ready = true;
      }
    }
  }  
  Process {
    running: true
    command: ["dconf", "watch", root.schemeKey]
    stdout: SplitParser {
      onRead: line => root._apply(line)
    }
  }
}
