pragma Singleton

import QtQml
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

// Session-lock state + password authentication. The UI (modules/lock) binds to
// `locked` and the auth properties; actual verification goes through PAM so the
// real account password is checked. Locked via IPC: `qs ipc call lock lock`.
Singleton {
  id: root

  property bool locked: false

  // Held true between a correct password and the surface actually releasing, so
  // the lock can play an exit animation before the compositor tears it down.
  property bool unlocking: false

  // Grabbed just before the lock engages: screen name -> screenshot path. The
  // lock surface blurs this frozen desktop out, since a real lock can't see the
  // live desktop behind it. `capturing` is the brief window while grim runs.
  property bool capturing: false
  property var shots: ({})

  property int _ready: 0
  property int _total: 0

  function lock() {
    if (locked || capturing)
      return;
    shots = ({});
    _ready = 0;
    _total = Quickshell.screens.length;
    capturing = true;
    captureTimeout.restart();
  }

  // Auth state the lock surface binds to
  property string password: ""
  property bool authenticating: false
  property bool error: false

  function _reportShot(name, path, ok) {
    if (!capturing)
      return;
    if (ok) {
      const next = Object.assign({}, shots);
      next[name] = path;
      shots = next;
    }
    _ready++;
    if (_ready >= _total)
      _engage();
  }

  function _engage() {
    if (!capturing)
      return;
    captureTimeout.stop();
    capturing = false;
    locked = true;
  }

  onLockedChanged: {
    if (!locked)
      cleanup.running = true;
  }

  // Safety net: engage anyway if a capture hangs or grim is missing
  Timer {
    id: captureTimeout
    interval: 1000
    onTriggered: root._engage()
  }

  // Give the exit animation (fade out, blur up, unblur) time to play, then
  // release the lock just as the desktop snapshot lands back on sharp.
  Timer {
    id: unlockTimer
    interval: 1180
    onTriggered: {
      root.locked = false;
      root.unlocking = false;
    }
  }

  Instantiator {
    active: root.capturing
    model: Quickshell.screens

    delegate: Process {
      required property var modelData
      readonly property string path: "/tmp/camelia-lock-" + modelData.name + ".ppm"

      command: ["sh", "-c", "grim -t ppm -o \"$1\" \"$2\"", "sh", modelData.name, path]
      running: true
      onExited: code => root._reportShot(modelData.name, path, code === 0)
    }
  }

  Process {
    id: cleanup
    command: ["sh", "-c", "rm -f /tmp/camelia-lock-*.ppm"]
  }

  function submit(candidate) {
    if (authenticating || candidate.length === 0)
      return;
    password = candidate;
    error = false;
    authenticating = true;
    if (!pam.start()) {
      authenticating = false;
      error = true;
      password = "";
    }
  }

  // PAM drives the exchange: start() prompts for a password, we answer with the
  // buffered value, and completed() reports success or failure. The user is
  // pinned so PAM only ever asks for the password, never the username.
  PamContext {
    id: pam
    config: "login"
    user: Quickshell.env("USER")

    onResponseRequiredChanged: {
      if (responseRequired)
        respond(root.password);
    }

    onCompleted: result => {
      root.authenticating = false;
      root.password = "";
      if (result === PamResult.Success) {
        root.error = false;
        root.unlocking = true;
        unlockTimer.restart();
      } else {
        root.error = true;
      }
    }
  }

  IpcHandler {
    target: "lock"

    function lock(): void {
      root.lock();
    }
  }
}
