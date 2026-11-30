pragma Singleton

import QtQuick
import Quickshell

Singleton {
  id: root

  property bool dark: false

  function toggleMode() {
    dark = !dark;
  }

  readonly property QtObject _accents: QtObject {
    readonly property color strawberry: "#cf8282"
    readonly property color orange: "#d4a266"
    readonly property color lemon: "#e3cd7f"
    readonly property color leaf: "#9ccc96"
    readonly property color mint: "#99cfac"
    readonly property color sky: "#90cdde"
    readonly property color blueberry: "#9bb0de"
    readonly property color grape: "#9b98d6"
    readonly property color plum: "#aa99d1"
    readonly property color lavender: "#cca3d6"
    readonly property color lilac: "#dbb4d3"
    readonly property color pink: "#edb7ca"
  }

  readonly property QtObject _light: QtObject {
    readonly property color foam: "#f8f4e9"
    readonly property color cream: "#f0e8da"
    readonly property color base: "#e6d9c8"
    readonly property color tea: "#decec1"
    readonly property color subtext2: "#6b564b"
    readonly property color subtext1: "#4f453f"
    readonly property color text: "#403732"
    readonly property color highlight: "#383029"
  }

  readonly property QtObject _dark: QtObject {
    readonly property color foam: "#6b564b"
    readonly property color cream: "#4f453f"
    readonly property color base: "#403732"
    readonly property color tea: "#383029"
    readonly property color subtext2: "#decec1"
    readonly property color subtext1: "#e6d9c8"
    readonly property color text: "#f0e8da"
    readonly property color highlight: "#f8f4e9"
  }

  readonly property QtObject _neutrals: dark ? _dark : _light

  readonly property color strawberry: _accents.strawberry
  readonly property color orange: _accents.orange
  readonly property color lemon: _accents.lemon
  readonly property color leaf: _accents.leaf
  readonly property color mint: _accents.mint
  readonly property color sky: _accents.sky
  readonly property color blueberry: _accents.blueberry
  readonly property color grape: _accents.grape
  readonly property color plum: _accents.plum
  readonly property color lavender: _accents.lavender
  readonly property color lilac: _accents.lilac
  readonly property color pink: _accents.pink

  readonly property color background: cream
  readonly property color surface: foam
  readonly property color surfaceAlt: base
  readonly property color border: tea
  readonly property color foreground: text
  readonly property color muted: subtext2
  readonly property color accent: lavender
  readonly property color error: strawberry
  readonly property color warning: orange
  readonly property color success: leaf

  readonly property int barThickness: 36
  readonly property int barMargin: 4
  readonly property int barEndPadding: 14
  readonly property int barSidePadding: 6
  readonly property int barSpacing: 8
  readonly property int barRadius: 16
  readonly property int barSize: barThickness + barMargin * 2
  readonly property int triggerSize: 4

  readonly property int revealDuration: 200
  readonly property int hideDelay: 400

  readonly property string fontSans: "Sniglet"
  readonly property string fontHeading: "Fredoka"
  readonly property string fontMono: "MonaspiceNe Nerd Font Propo"

  readonly property int sizeSmall: 12
  readonly property int sizeNormal: 14
  readonly property int sizeLarge: 16

  readonly property int workspaceSpacing: 6
  readonly property int workspacePadding: 3
  readonly property int workspaceRadius: 8
  readonly property int workspaceIconSize: 16
  readonly property int workspaceColumnPadding: 2
  readonly property int workspaceColumnSpacing: 2
  readonly property int workspaceColumnRadius: 5

  readonly property color shadowColor: dark ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(0, 0, 0, 0.25)
  readonly property real shadowBlur: 1.0
  readonly property int shadowBlurMax: 20
  readonly property int shadowOffset: 2

  readonly property int notificationWidth: 320
  readonly property int notificationSpacing: 6
  readonly property int notificationPadding: 8
  readonly property int notificationIconSize: 24

  readonly property int launcherWidth: 520
  readonly property int launcherItemHeight: 44
  readonly property int launcherIconSize: 24
  readonly property int launcherVisibleItems: 8

  readonly property int colorTransition: 300

  property color foam: _neutrals.foam
  property color cream: _neutrals.cream
  property color base: _neutrals.base
  property color tea: _neutrals.tea
  property color subtext2: _neutrals.subtext2
  property color subtext1: _neutrals.subtext1
  property color text: _neutrals.text
  property color highlight: _neutrals.highlight

  Behavior on foam { ColorAnimation { duration: root.colorTransition } }
  Behavior on cream { ColorAnimation { duration: root.colorTransition } }
  Behavior on base { ColorAnimation { duration: root.colorTransition } }
  Behavior on tea { ColorAnimation { duration: root.colorTransition } }
  Behavior on subtext2 { ColorAnimation { duration: root.colorTransition } }
  Behavior on subtext1 { ColorAnimation { duration: root.colorTransition } }
  Behavior on text { ColorAnimation { duration: root.colorTransition } }
  Behavior on highlight { ColorAnimation { duration: root.colorTransition } }

  readonly property list<color> accents: [
    strawberry, orange, lemon, leaf, mint, sky,
    blueberry, grape, plum, lavender, lilac, pink
  ]

  function accentFor(key) {
    let hash = 0;
    for (let i = 0; i < key.length; i++)
    hash = (hash * 31 + key.charCodeAt(i)) | 0;
    return accents[Math.abs(hash) % accents.length];
  }

  function shade(color, amount) {
    return dark ? Qt.lighter(color, 1 + amount) : Qt.darker(color, 1 + amount);
  }

  // Resolve a palette name (e.g. "Lemon", "Sky" from external data) to its accent
  function accentByName(name) {
    if (!name)
      return accent;
    return root[name.toLowerCase()] ?? accent;
  }
}

