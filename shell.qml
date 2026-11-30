import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.components
import qs.services
import qs.modules.bar
import qs.modules.notifications
import qs.modules.launcher
import qs.modules.transition
import qs.modules.power
import qs.modules.lock

ShellRoot {
  Component.onCompleted: Wallpaper.apply()
  Variants {
    model: Quickshell.screens

    delegate: Scope {
      id: screenScope

      required property ShellScreen modelData

      Bar {
        id: topBar
        screen: screenScope.modelData
        edge: Edges.Top

        Item {
          Layout.fillWidth: true
          Layout.fillHeight: true

          Resources {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
          }

          Workspaces {
            anchors.centerIn: parent
            screen: screenScope.modelData
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.barSpacing

            BrightnessItem { screen: screenScope.modelData }
            VolumeItem {}
            Battery {}
            Clock {}
            NotificationToggle { anchors.verticalCenter: parent.verticalCenter }
            ThemeToggle { anchors.verticalCenter: parent.verticalCenter }
          }
        }
      }

      Bar {
        id: bottomBar
        screen: screenScope.modelData
        edge: Edges.Bottom

        Item {
          Layout.fillWidth: true
          Layout.fillHeight: true

          Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.barSpacing

            NetworkItem {
              anchors.verticalCenter: parent.verticalCenter
            }

            BluetoothItem {
              anchors.verticalCenter: parent.verticalCenter
            }

            Tray {
              anchors.verticalCenter: parent.verticalCenter
            }
          }

          HorologiumItem {
            anchors.centerIn: parent
          }

          MediaItem {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
          }
        }
      }

      NotificationPopups {
        screen: screenScope.modelData
        visible: screenScope.modelData.name === Niri.focusedOutput
      }

      ThemeTransitionOverlay {
        targetScreen: screenScope.modelData
      }

      PowerMenu {
        screen: screenScope.modelData
        focused: screenScope.modelData.name === Niri.focusedOutput
      }
    }
  }

  LauncherWindow {}

  LockScreen {}

  IpcHandler {
    target: "launcher"

    function toggle(): void {
      Launcher.toggle("apps");
    }

    function toggleClipboard(): void {
      Launcher.toggle("clipboard");
    }

    function close(): void {
      Launcher.close();
    }
  }

  IpcHandler {
    target: "theme"

    function toggle(): void {
      ColorScheme.toggle();
    }

    function set(mode: string): void {
      const value = mode === "dark";
      if (value !== Theme.dark)
      ThemeTransition.run(() => ColorScheme.setDark(value));
    }

    function get(): string {
      return Theme.dark ? "dark" : "light";
    }
  }

}
