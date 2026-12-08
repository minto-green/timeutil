# Timeutil

Wayland autoclicker and multi-mode time utility plugin for the [Omarchy](https://omarchy.org) shell (`sphyr.autoclicker`).

![Timeutil Preview](preview.png)

## Features

- **Autoclicker (`uinput` native C helper)**
  - Defaults to **1s Interval** (switchable between **Interval** in `ms`, `s`, `m`, `h` and **1–100 CPS**) driven by `timerfd_create(CLOCK_MONOTONIC)` + `poll()`.
  - **Left / Right / Middle** mouse buttons and **Single / Double** click modes.
  - **Stop Conditions**: `Infinite`, `Click Limit` (after N clicks), or `On Countdown` (linked to the Countdown timer).
  - **Start Delay** (defaults to `3s`; pressing **Start** in the UI automatically enforces at least a `2s` grace delay so you never accidentally click `Stop` under your cursor).
  - **Follow Cursor** or **Fixed `(X, Y)`** coordinates (`Pick (3s)` via `hyprctl cursorpos`).
  - **Safety**: Automatically stops clicking and rejects synthetic input while the session is locked (`shell.sessionLocked`), with no replay on unlock—see [SAFETY.md](SAFETY.md).
- **Countdown**
  - `Hours` / `Minutes` / `Seconds` steppers + quick presets (`30s`, `1m`, `5m`, `15m`, `30m`, `1h`).
  - Desktop notification + chime, with optional **On Zero** action (`Notify & Chime only`, `Start Autoclicker`, or `Stop Autoclicker`).
- **Remind Every**
  - Drift-free recurring alerts every N `Seconds`, `Minutes`, or `Hours` with custom message, chime, and optional **Also Click 1x** trigger.
- **Alarms**
  - Wall-clock `HH:MM` alarms (`Once` or `Daily`) with custom label, chime + notification, enable/disable toggle, and **On Ring** action (`Notify & Chime`, `Start Clicker`, or `Stop Clicker`).
- **Timer (Stopwatch)**
  - Count-up elapsed clock with tenths, Pause/Resume, Lap splits, and Reset.

## External Dependencies

- **Omarchy shell** (Quickshell + Hyprland, `omarchy-notification-send`, `hyprctl`)
- **`/dev/uinput`** write access (standard for unprivileged local Omarchy desktop sessions)
- **`gcc`** — compiles `src/clicker.c` to `bin/autoclicker-helper` automatically on first run (or manually via `bash src/build.sh`)
- **`python3`** — used by `state-io` for symlink-safe atomic persistence under `~/.local/state/sphyr-autoclicker/`
- **`pw-play`** or **`paplay`** (optional) — plays `/usr/share/sounds/freedesktop/stereo/*.oga` chimes for timers, reminders, and alarms

## Installation

> [!NOTE]
> The autoclicker and global hotkey (`SUPER + F1`) **do not work until you enable the plugin** and restart the shell (`omarchy-restart-shell`). If you installed without `--enable` (e.g., from Omaplug), enable **Timeutil** first and run `omarchy-restart-shell` so the background service and `uinput` helper initialize.

### Via Omarchy CLI

```bash
omarchy plugin add https://github.com/minto-green/timeutil.git --enable
omarchy-restart-shell
```

### Manual Local Install

Copy the repository folder to `~/.config/omarchy/plugins/sphyr.autoclicker`, then enable it:

```bash
omarchy plugin enable sphyr.autoclicker --section center
omarchy-restart-shell
```

To pre-compile the native `uinput` helper before first run:

```bash
bash ~/.config/omarchy/plugins/sphyr.autoclicker/src/build.sh
```

## Bar Controls & Keybinds

- **Global Hotkey (`SUPER + F1` default)**: Toggle the autoclicker from anywhere (`Off`, `SUPER+F1`, `SUPER+F8`, or `F8` selectable inside the Clicker panel, with conflict checking via `hyprctl -j binds`).
- **Left-click** bar pill: open/close the Focus Ring panel.
- **Right-click** bar pill: toggle the autoclicker on/off.
- **Middle-click** bar pill: emergency stop clicker & silence active chimes.

For custom keybinds or permanent `~/.config/hypr/bindings.lua` entries, see **[KEYBINDS.md](KEYBINDS.md)**.

## Removal

### Via Omarchy CLI

```bash
omarchy plugin remove sphyr.autoclicker
omarchy-restart-shell
```

### Manual Removal

1. Delete the plugin directory and optional saved state:
   ```bash
   rm -rf ~/.config/omarchy/plugins/sphyr.autoclicker ~/.local/state/sphyr-autoclicker
   ```
2. Remove the `"id": "sphyr.autoclicker"` entry from `~/.config/omarchy/shell.json`.
3. If you added custom bindings in `~/.config/hypr/bindings.lua`, remove them and run `hyprctl reload`.
4. Restart the shell:
   ```bash
   omarchy-restart-shell
   ```

## License

MIT — see [LICENSE](LICENSE).
