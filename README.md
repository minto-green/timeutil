# Timeutil

Wayland autoclicker and multi-mode time utility plugin for the [Omarchy](https://omarchy.org) shell (`sphyr.autoclicker`).

![Timeutil Preview](assets/preview.png)

## Features

- **Autoclicker (`uinput` native C helper)**
  - **1–100 CPS** or custom **Interval** (`ms`, `s`, `m`, `h`) driven by `timerfd_create(CLOCK_MONOTONIC)` + `poll()`.
  - **Left / Right / Middle** mouse buttons and **Single / Double** click modes.
  - **Stop Conditions**: `Infinite`, `Click Limit` (after N clicks), or `On Countdown` (linked to the Countdown timer).
  - **Start Delay** countdown and **Follow Cursor** or **Fixed `(X, Y)`** coordinates (`Pick (3s)` via `hyprctl cursorpos`).
  - **Safety**: Automatically stops clicking when the session locks (`shell.sessionLocked`) and guarantees button release on `STOP` / `SIGTERM` / shell reload.
- **Countdown**
  - `Hours` / `Minutes` / `Seconds` steppers + quick presets (`30s`, `1m`, `5m`, `15m`, `30m`, `1h`).
  - Desktop notification + chime, with optional **On Zero** action (`Notify & Chime only`, `Start Autoclicker`, or `Stop Autoclicker`).
- **Remind Every**
  - Drift-free recurring alerts every N `Seconds`, `Minutes`, or `Hours` with custom message, chime, and optional **Also Click 1x** trigger.
- **Alarms**
  - Wall-clock `HH:MM` alarms (`Once` or `Daily`) with custom label, chime + notification, enable/disable toggle, and **On Ring** action (`Notify & Chime`, `Start Clicker`, or `Stop Clicker`).
- **Timer (Stopwatch)**
  - Count-up elapsed clock with tenths, Pause/Resume, Lap splits, and Reset.

## Requirements

- Omarchy shell (Quickshell + Hyprland)
- Write access to `/dev/uinput` (standard on Omarchy desktop sessions)
- `gcc` (used to compile `src/clicker.c` -> `bin/autoclicker-helper` automatically on first run, or manually via `bash src/build.sh`)
- `python3` (for atomic state persistence via `state-io`)

## Installation

### Via Omarchy CLI (after pushing to GitHub)

```bash
omarchy plugin add https://github.com/minto-green/timeutil.git --enable
omarchy-restart-shell
```

### Manual Local Install

```bash
git clone https://github.com/minto-green/timeutil.git ~/.config/omarchy/plugins/sphyr.autoclicker
bash ~/.config/omarchy/plugins/sphyr.autoclicker/src/build.sh
omarchy plugin enable sphyr.autoclicker --section center
omarchy-restart-shell
```

## Bar Controls & Custom Keybinds

- **Left-click** bar pill: open/close the Focus Ring panel.
- **Right-click** bar pill: toggle the autoclicker on/off.
- **Middle-click** bar pill: emergency stop clicker & silence active chimes.

You can bind any custom global shortcut in `~/.config/hypr/bindings.lua` using the exposed IPC endpoints:

```lua
o.bind("SUPER + ALT + C", "Timeutil toggle clicker", "omarchy-shell sphyr-autoclicker toggle")
o.bind("SUPER + ALT + X", "Timeutil emergency stop", "omarchy-shell sphyr-autoclicker stop")
```

### Available IPC Methods (`omarchy-shell sphyr-autoclicker <method>`)

`status`, `toggle`, `start`, `stop`, `clickOnce`, `startCountdown [seconds]`, `pauseCountdown`, `stopCountdown`, `startReminder`, `stopReminder`, `toggleStopwatch`, `resetStopwatch`, `alarmsList`, `addAlarm <hour> <min> <label>`, `toggleAlarm <id>`, `deleteAlarm <id>`, `stopChime`.

## License

MIT
