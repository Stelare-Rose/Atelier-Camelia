pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The currently running event from the Horologium time-tracker's SQLite DB.
// The running event is the Records row with no end time; polled read-only (the
// DB is WAL, so this never contends with Horologium writing).
Singleton {
  id: root

  readonly property string dbPath: Quickshell.env("HOME") + "/.cache/Horologium/main.db"

  property bool active: false
  property string eventName: ""
  property real startMs: 0
  property string projectName: ""
  property string projectColor: "" // palette name, e.g. "Lemon"; "" if none
  property var tags: []             // [{ name, color }], color a palette name or ""
  property string hash: ""   // content hash (kept as text — exceeds JS int range)

  // Tag name/color lists are joined with the unit-separator so values can't
  // collide with the separator; each color cell is itself a JSON array of names.
  // fingerprint is CAST to text so JSON.parse doesn't round the 19-digit integer.
  readonly property string _query: "SELECT COALESCE(r.name,'') AS name, r.start AS start,"
    + " COALESCE(p.name,'') AS project, COALESCE(p.color,'') AS project_color,"
    + " CAST(r.fingerprint AS TEXT) AS fingerprint,"
    + " (SELECT GROUP_CONCAT(t.name, char(31)) FROM RecordsTags rt JOIN Tags t ON t.id=rt.tag_id WHERE rt.record_id=r.id) AS tag_names,"
    + " (SELECT GROUP_CONCAT(COALESCE(t.color,''), char(31)) FROM RecordsTags rt JOIN Tags t ON t.id=rt.tag_id WHERE rt.record_id=r.id) AS tag_colors"
    + " FROM Records r LEFT JOIN Projects p ON p.id=r.project"
    + " WHERE r.end IS NULL ORDER BY r.start DESC LIMIT 1;"

  // Pull the first palette name out of a DB color cell (a JSON array like ["Sky"])
  function _firstColor(cell) {
    if (!cell)
      return "";
    try {
      const names = JSON.parse(cell);
      return Array.isArray(names) && names.length > 0 ? names[0] : "";
    } catch (error) {
      return "";
    }
  }

  function _parse(text) {
    let rows;
    try {
      rows = JSON.parse(text);
    } catch (error) {
      return; // keep prior state on a bad read
    }

    if (!rows || rows.length === 0) {
      active = false;
      eventName = "";
      tags = [];
      projectName = "";
      projectColor = "";
      return;
    }

    const row = rows[0];
    eventName = row.name ?? "";
    startMs = Number(row.start) || 0;
    projectName = row.project ?? "";
    projectColor = _firstColor(row.project_color);

    const names = row.tag_names ? String(row.tag_names).split("\x1f") : [];
    const colors = row.tag_colors ? String(row.tag_colors).split("\x1f") : [];
    tags = names.map((name, index) => ({
      name: name,
      color: _firstColor(colors[index])
    }));

    active = true;
  }

  function _parseHash(text){
    hash = text.split(": ")[1].trim().replace(/\x1b\[[0-9;]*m/g, "")
  }

  Timer {
    interval: 3000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: { 
      query.running = true
      queryHash.running = true;
    }
  }

  Process {
    id: query
    command: ["sqlite3", "-readonly", "-json", root.dbPath, root._query]
    stdout: StdioCollector {
      onStreamFinished: root._parse(text)
    }
  }

  Process {
    id: queryHash
    command: ["horologium", "hash"]
    stdout: StdioCollector {
      onStreamFinished: root._parseHash(text)
    }
  }
}
