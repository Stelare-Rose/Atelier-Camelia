pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Session power menu state + actions. Opened over IPC (e.g. a niri power-key
// bind: `qs ipc call power toggle`).
Singleton {
  id: root

  property bool open: false

  function show() {
    open = true;
  }

  function hide() {
    open = false;
  }

  function toggle() {
    open = !open;
  }

  function quitNiri() {
    Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
    hide();
  }

  function shutdown() {
    Quickshell.execDetached(["systemctl", "poweroff"]);
    hide();
  }

  function restart() {
    Quickshell.execDetached(["systemctl", "reboot"]);
    hide();
  }

  IpcHandler {
    target: "power"

    function toggle(): void {
      root.toggle();
    }

    function show(): void {
      root.show();
    }

    function hide(): void {
      root.hide();
    }
  }
}
