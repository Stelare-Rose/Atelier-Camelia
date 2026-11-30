import QtQuick
import qs.config
import qs.services
import qs.modules.bar.network

StatItem {
  id: root

  readonly property alias popup: popup

  // Nerd Font MDI glyphs
  readonly property string ethernetGlyph: "\u{F0200}" // nf-md-ethernet
  readonly property string wifiOffGlyph: "\u{F092D}"  // nf-md-wifi_strength_off_outline

  function strengthGlyph(signal) {
    if (signal >= 75) return "\u{F0928}"; // wifi_strength_4
    if (signal >= 50) return "\u{F0925}"; // wifi_strength_3
    if (signal >= 25) return "\u{F0922}"; // wifi_strength_2
    return "\u{F091F}";                    // wifi_strength_1
  }

  icon: {
    if (Network.primaryType === "ethernet")
      return ethernetGlyph;
    if (Network.primaryType === "wifi")
      return strengthGlyph(Network.activeSignal);
    return wifiOffGlyph; // off or disconnected
  }
  label: Network.label
  textColor: Network.primaryType === "none" ? Theme.muted : Theme.accent

  HoverHandler {
    id: hover
  }

  NetworkPopup {
    id: popup

    anchorItem: root
    triggerHovered: hover.hovered

    onOpenChanged: Network.listing = open
  }
}
