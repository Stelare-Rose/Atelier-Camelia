import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.config
import qs.components
import qs.utils

StatItem {
  id: root

  readonly property var device: UPower.displayDevice
  readonly property real level: device.percentage
  readonly property bool charging: device.state === UPowerDeviceState.Charging

  // Seconds UPower estimates until the battery is empty (discharging) or full
  // (charging). Either can be 0 while UPower is still gathering a reading.
  readonly property int secondsLeft: charging ? device.timeToFull : device.timeToEmpty

  readonly property string estimate: {
    if (device.state === UPowerDeviceState.FullyCharged)
      return "Fully charged";
    if (secondsLeft <= 0)
      return "Estimating…";
    return Format.remaining(secondsLeft) + (charging ? " until full" : " remaining");
  }

  readonly property list<string> levelIcons: [
    "\u{F008E}", "\u{F007A}", "\u{F007B}", "\u{F007C}", "\u{F007D}", "\u{F007E}",
    "\u{F007F}", "\u{F0080}", "\u{F0081}", "\u{F0082}", "\u{F0079}"
  ]

  visible: device.isLaptopBattery
  icon: charging ? "\u{F0084}" : levelIcons[Math.round(level * 10)] // nf-md-battery_charging
  label: Format.percent(level)

  textColor: {
    if (charging)
    return Theme.accent;
    if (level <= 0.15)
    return Theme.error;
    return Theme.success;
  }

  HoverHandler {
    id: hover
  }

  BarPopup {
    anchorItem: root
    triggerHovered: hover.hovered

    RowLayout {
      spacing: Theme.barSpacing

      StyledText {
        isMono: true
        text: root.icon
        color: root.textColor
      }

      StyledText {
        text: root.estimate
      }
    }
  }
}
