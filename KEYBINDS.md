# Timeutil Hotkeys & Custom Keybinds (Hyprland / Omarchy)

Timeutil includes a **built-in global hotkey toggle** (`SUPER + F1` by default, or switch between `Off`, `SUPER+F1`, `SUPER+F8`, and `F8` inside the Clicker panel). On startup, `Service.qml` checks `hyprctl -j binds` for conflicts and registers the shortcut via `hyprctl eval` (`o.bind(...)`), cleanly unbinding it when set to `Off` or unloaded.

If you want a **custom keybind**—or a binding that persists across `hyprctl reload`—add it directly to your Hyprland config.

---

## Option 1: Built-in Selector (Zero Config)

Open the Timeutil bar widget (`Clicker` view) and pick one of the built-in presets under **Global Hotkey (Toggle Clicker)**:
- `Off`
- `SUPER+F1` *(default)*
- `SUPER+F8`
- `F8`

---

## Option 2: Permanent Custom Keybind (`~/.config/hypr/bindings.lua`)

1. Check for existing keybind conflicts:
   ```bash
   omarchy menu keybindings --print
   ```
2. Add your preferred bindings to `~/.config/hypr/bindings.lua`:
   ```lua
   -- Timeutil (sphyr.autoclicker)
   o.bind("SUPER + F1", "Timeutil toggle clicker", "omarchy-shell sphyr-autoclicker toggle")
   o.bind("SUPER + ALT + X", "Timeutil stop clicker", "omarchy-shell sphyr-autoclicker stop")
   ```
   *(Using `"Timeutil toggle clicker"` as the description lets Timeutil's UI detect your `bindings.lua` entry and display `Active` automatically.)*

*(If your Omarchy installation uses `~/.config/hypr/bindings.conf` instead of Lua:)*
```ini
bindd = SUPER, F1, Timeutil toggle clicker, exec, omarchy-shell sphyr-autoclicker toggle
bindd = SUPER ALT, X, Timeutil stop clicker, exec, omarchy-shell sphyr-autoclicker stop
```

3. Reload Hyprland:
   ```bash
   hyprctl reload
   ```

---

## Option 3: Omaplug Shortcut Picker

If you use [Omaplug](https://github.com/fross100/omaplug), open Omaplug, select **Timeutil → ⋮ → Keyboard shortcut**, and press your preferred key combination to open/toggle the panel.

---

## Available IPC Commands

Service IPC (`omarchy-shell sphyr-autoclicker <method> [arg]`):
- `toggle` — start/stop the autoclicker (respects your Start Delay)
- `start` / `stop` — explicit start or emergency stop
- `clickOnce` — trigger one single/double click using current button settings
- `startCountdown [seconds]` / `pauseCountdown` / `stopCountdown`
- `startReminder` / `stopReminder`
- `toggleStopwatch` / `resetStopwatch`
- `alarmsList` / `addAlarm <hour> <minute> <label>` / `toggleAlarm <id>` / `deleteAlarm <id>`
- `stopChime` — silence any active alarm or timer chime
- `status` — JSON snapshot of all engines

Panel UI IPC (`omarchy-shell sphyr.autoclicker <method>`):
- `open` / `close` / `toggle`
- `openMode <clicker|countdown|remind|alarm|timer>`
