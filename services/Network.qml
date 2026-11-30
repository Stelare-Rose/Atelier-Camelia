pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// NetworkManager state + actions, driven by nmcli. Everything Wi-Fi is guarded
// on wifiPresent so a machine with no adapter stays inert.
Singleton {
  id: root

  // --- State the UI binds to ---
  property bool wifiPresent: false
  property bool wifiEnabled: false
  property bool ethernetConnected: false

  property string activeSsid: ""
  property int activeSignal: 0

  // Visible networks: { ssid, signal, secured, active, known }
  property var networks: []

  // SSID currently being connected to, and the last failure (cleared on success)
  property string connecting: ""
  property string lastError: ""
  // The SSID the last failure belongs to, so its row can re-prompt for a password
  property string lastErrorSsid: ""

  // Set by the popup while it's open, to drive live rescans
  property bool listing: false

  readonly property string primaryType: activeSsid !== "" ? "wifi"
    : ethernetConnected ? "ethernet" : "none"

  readonly property string label: activeSsid !== "" ? activeSsid
    : ethernetConnected ? "Wired" : "Offline"

  property string _wifiDevice: ""

  // --- Actions ---
  function refresh() {
    refreshTimer.restart();
  }

  function rescan() {
    if (wifiPresent && wifiEnabled)
      Quickshell.execDetached(["nmcli", "device", "wifi", "rescan"]);
  }

  function setWifiEnabled(on) {
    Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]);
  }

  function connect(ssid) {
    if (!wifiPresent)
      return;
    connecting = ssid;
    lastError = "";
    lastErrorSsid = "";
    connectProc.command = ["nmcli", "device", "wifi", "connect", ssid];
    connectProc.running = true;
  }

  function connectWithPassword(ssid, password) {
    if (!wifiPresent)
      return;
    connecting = ssid;
    lastError = "";
    lastErrorSsid = "";
    connectProc.command = ["nmcli", "device", "wifi", "connect", ssid, "password", password];
    connectProc.running = true;
  }

  function disconnect() {
    if (_wifiDevice !== "")
      Quickshell.execDetached(["nmcli", "device", "disconnect", _wifiDevice]);
  }

  function forget(ssid) {
    Quickshell.execDetached(["nmcli", "connection", "delete", "id", ssid]);
  }

  // --- Internals ---

  // Split one terse (-t) nmcli line on unescaped ':' and unescape '\:' / '\\'
  function _split(line) {
    const parts = [];
    let current = "";
    for (let i = 0; i < line.length; i++) {
      const c = line[i];
      if (c === "\\" && i + 1 < line.length) {
        current += line[++i];
      } else if (c === ":") {
        parts.push(current);
        current = "";
      } else {
        current += c;
      }
    }
    parts.push(current);
    return parts;
  }

  function _parse(text) {
    // The refresh command prints each query under an "@<section>" marker line
    const sections = {};
    let key = "";
    for (const line of text.split("\n")) {
      if (line.startsWith("@")) {
        key = line.slice(1);
        sections[key] = [];
      } else if (key && line.length > 0) {
        sections[key].push(line);
      }
    }

    // Devices → adapter presence + ethernet/wifi link state
    let wifiDev = "";
    let wifiHere = false;
    let ethUp = false;
    for (const line of sections.status ?? []) {
      const [device, type, state] = _split(line);
      if (type === "wifi") {
        wifiHere = true;
        wifiDev = device;
      } else if (type === "ethernet" && state.startsWith("connected")) {
        ethUp = true;
      }
    }
    wifiPresent = wifiHere;
    _wifiDevice = wifiDev;
    ethernetConnected = ethUp;

    wifiEnabled = (sections.radio ?? [""])[0].trim() === "enabled";

    // Saved wireless connection names == known SSIDs
    const known = new Set();
    for (const line of sections.saved ?? []) {
      const [name, type] = _split(line);
      if (type.includes("wireless"))
        known.add(name);
    }

    // Visible access points, de-duped by SSID (keep strongest), active first
    const seen = {};
    let activeName = "";
    let activeSig = 0;
    for (const line of sections.wifi ?? []) {
      const [inUse, ssid, signal, security] = _split(line);
      if (!ssid)
        continue; // hidden network

      const sig = Number(signal) || 0;
      const active = inUse === "*";
      if (active) {
        activeName = ssid;
        activeSig = sig;
      }

      const existing = seen[ssid];
      if (!existing || sig > existing.signal) {
        seen[ssid] = {
          ssid: ssid,
          signal: sig,
          secured: security !== "" && security !== "--",
          active: active,
          known: known.has(ssid)
        };
      } else if (active) {
        existing.active = true;
      }
    }

    const list = Object.values(seen).sort((a, b) => {
      if (a.active !== b.active)
        return a.active ? -1 : 1;
      return b.signal - a.signal;
    });

    networks = wifiHere ? list : [];
    activeSsid = activeName;
    activeSignal = activeSig;
  }

  Component.onCompleted: refresh()

  // Coalesce bursts of change events into a single refresh, never overlapping
  Timer {
    id: refreshTimer
    interval: 250
    onTriggered: {
      if (refreshProc.running)
        refreshTimer.restart();
      else
        refreshProc.running = true;
    }
  }

  Process {
    id: refreshProc
    command: ["sh", "-c",
      "echo @status; nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status;"
      + "echo @radio; nmcli -t -f WIFI radio;"
      + "echo @saved; nmcli -t -f NAME,TYPE connection show;"
      + "echo @wifi; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list 2>/dev/null"]
    stdout: StdioCollector {
      onStreamFinished: root._parse(text)
    }
  }

  // Any NetworkManager change triggers a debounced refresh
  Process {
    running: true
    command: ["nmcli", "monitor"]
    stdout: SplitParser {
      onRead: () => root.refresh()
    }
  }

  // While the popup is open, keep the scan list fresh
  Timer {
    interval: 5000
    repeat: true
    running: root.listing && root.wifiPresent && root.wifiEnabled
    triggeredOnStart: true
    onTriggered: {
      root.rescan();
      root.refresh();
    }
  }

  Process {
    id: connectProc
    stdout: StdioCollector {}
    stderr: StdioCollector {
      id: connectErr
    }
    onExited: (code, status) => {
      const ssid = root.connecting;
      root.connecting = "";
      if (code === 0) {
        root.lastError = "";
        root.lastErrorSsid = "";
      } else {
        root.lastError = connectErr.text.trim() || "Connection failed";
        root.lastErrorSsid = ssid;
      }
      root.refresh();
    }
  }
}
