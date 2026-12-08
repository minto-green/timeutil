# Timeutil Hotkeys & Custom Keybinds (Hyprland / Omarchy)

Timeutil includes a **built-in global hotkey toggle** (`SUPER + F1` by default, or switch between `Off`, `SUPER+F1`, `SUPER+F8`, and `F8` inside the Clicker panel). On startup, `Service.qml` checks `hyprctl -j binds` for conflicts and registers the shortcut via `hyprctl eval` (`o.bind(...)`), cleanly unbinding it when set to `Off` or unloaded.

If you want a **custom keybind** (or a binding that persists across `hyprctl reload` even before the bar loads), add it to `~/.config/hypr/bindings.lua`.

---

## Option 1: Ask Your AI Coding Agent

Paste this prompt to your AI agent (Codex, Claude Code, Antigravity, etc.):

> Read `~/.config/omarchy/plugins/sphyr.autoclicker/KEYBINDS.md` (or this repo's `KEYBINDS.md`) and set up custom Hyprland keybindings for Timeutil in `~/.config/hypr/bindings.lua` (checking for conflicts first with `omarchy menu keybindings --print`).

### Instructions for the AI Agent

1. **Check for existing keybind conflicts** first:
   ```bash
   omarchy menu keybindings --print
   ```
2. **Inspect** `~/.config/hypr/bindings.lua` (Omarchy v4 uses Lua `o.bind(...)`; older setups use `~/.config/hypr/bindings.conf` with Hyprland `bindd = ...`).
3. **Add the bindings** using Omarchy's helper (`o.bind`)—do **not** overwrite existing user overrides:
   ```lua
   -- Timeutil (sphyr.autoclicker)
   o.bind("SUPER + F1", "Timeutil toggle clicker", "omarchy-shell sphyr-autoclicker toggle")
   o.bind("SUPER + ALT + X", "Timeutil stop clicker", "omarchy-shell sphyr-autoclicker stop")
   ```
   *(Using `"Timeutil toggle clicker"` as the description lets Timeutil's UI detect your `bindings.lua` entry and display `Active` automatically.)*
4. **Verify** Hyprland parses the config without errors and confirm the IPC target responds:
   ```bash
   hyprctl reload
   omarchy-shell sphyr-autoclicker status
   ```

---

## Option 2: Manual Setup (`~/.config/hypr/bindings.lua`)

Add these lines to `~/.config/hypr/bindings.lua`:

```lua
-- Timeutil (sphyr.autoclicker)
o.bind("SUPER + F1", "Timeutil toggle clicker", "omarchy-shell sphyr-autoclicker toggle")
o.bind("SUPER + ALT + X", "Timeutil stop clicker", "omarchy-shell sphyr-autoclicker stop")
```

*(If your Omarchy installation uses `~/.config/hypr/bindings.conf` instead of Lua:)*
```ini
bindd = SUPER, F1, Timeutil toggle clicker, exec, omarchy-shell sphyr-autoclicker toggle
bindd = SUPER ALT, X, Timeutil stop clicker, exec, omarchy-shell sphyr-autoclicker stop
```

Then reload Hyprland:
```bash
hyprctl reload
```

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
