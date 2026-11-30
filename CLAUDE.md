# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Atelier Camelia is a personal [Quickshell](https://quickshell.outfoxxed.me/) desktop shell (bar, notifications, launcher, volume/brightness control) written in QML, targeting the [Niri](https://github.com/YaLTeR/niri) Wayland compositor. `shell.qml` is the entry point (`ShellRoot`). It is a personal config — "use at your own risk."

## Commands

- **Enter dev environment:** `nix develop` — provides Quickshell, the required Qt6 modules, and `claude-code`, then drops into a `tmux` session named `Camelia`.
- **Run the shell:** `qs -p shell.qml` (from the repo root) to launch Quickshell against this config. Reload is live; Quickshell re-evaluates QML on file change.
- There is no build step, test suite, or linter — this is interpreted QML.

## Module / import system

Quickshell maps the repo root to the `qs.*` import namespace by directory, with no `qmldir` files:
- `qs.config` → `config/`, `qs.components` → `components/`, `qs.services` → `services/`, `qs.modules.bar` → `modules/bar/`, etc.
- Each `.qml` file is a type named after the file. Files beginning with `pragma Singleton` (everything in `config/`, `services/`, `utils/`) are global singletons — reference them by type name directly (e.g. `Theme.accent`, `Niri.workspaces`, `Launcher.toggle(...)`). Do not instantiate singletons.

## Architecture

The split is **services (state/logic, singletons)** vs. **modules + components (UI)**, mediated by the central **`config/Theme.qml`** singleton.

- **`config/Theme.qml`** — single source of truth for all styling: the color palette (a fixed accent set plus light/dark neutral ramps swapped via the `dark` property), every dimension/spacing/radius, fonts, animation durations. UI code must pull values from `Theme` rather than hardcoding. `Theme.accentFor(key)` hashes a string to a stable accent color; `Theme.shade(color, amount)` lightens/darkens depending on mode. `config/Meta.qml` holds the app name and `version` (bump on releases — see git history).

- **`services/`** — each singleton owns one external integration and exposes reactive QML properties the UI binds to. They talk to the system via `Quickshell.execDetached([...])` (fire-and-forget) or `Quickshell.Io.Process` + `SplitParser`/`StdioCollector` (streaming/collecting output). Key ones:
  - `Niri.qml` — subscribes to `niri msg --json event-stream`, reduces events into `workspaces`/`windows` arrays with immutable updates, and exposes helpers (`workspacesOn`, `columnsOn`, `focusWindow`, `action`). This is the compositor state backbone.
  - `ColorScheme.qml` — bridges `Theme.dark` with the system: reads/watches the GNOME `dconf` color-scheme key and, on change, propagates the mode to nvim/tmux/a cache statefile via `_publish()`.
  - `Launcher.qml`, `Notifications.qml`, `Audio.qml`, `Brightness.qml`/`BrightnessMonitor.qml`, `SystemStats.qml`, `AppUsage.qml`, `Wallpaper.qml`, `BarState.qml`.

- **`modules/`** — composed UI features: `bar/` (the top bar and its items — Workspaces, Clock, Battery, volume/brightness controls, popups), `notifications/`, `launcher/`.

- **`components/`** — reusable styled primitives (`StyledText`, `StyledSlider`, `BarSurface`, `Shadow`, `Border`, etc.) used across modules.

- **`IpcHandler`** blocks (in `shell.qml` and some services) expose named IPC targets/functions callable externally via `qs ipc call <target> <function>` — this is how Niri keybinds drive the shell (e.g. `launcher toggle`, `theme toggle`, `bars togglePinned`). When adding a user-facing toggle, wire it through an `IpcHandler`.

## Conventions

- Indentation is 2 spaces in QML files (note `flake.nix` uses tabs).
- Comment sparingly, and only to explain *why* — intent, gotchas, non-obvious tradeoffs, or opaque values (e.g. a glyph escape). Don't add comments that restate what the code already says, and avoid section-label comments that just name the block below.
- Services keep state in reactive properties and update arrays immutably (`Object.assign`/`map`/`filter`) so bindings re-fire — follow this pattern rather than mutating in place.
- Runtime dependencies are external CLIs (see `readme.md`): `niri`, `brightnessctl`, `ddcutil`, `upower`, pipewire/wireplumber, `libqalculate`, `cliphist`, `wl-clipboard`, `dconf`, plus `intel-gpu-tools`/`nvidia-smi`. New system interactions should go through a service, not inline in a UI component.
