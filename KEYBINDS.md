# Setting Up Timeutil Keybinds (Hyprland / Omarchy)

Omarchy shell plugins cannot ship global Hyprland keybindings inside a plugin repo, so keybinds are configured locally in your Hyprland user config after installing **Timeutil**.

---

## Option 1: Ask Your AI Coding Agent

After installing Timeutil, paste this prompt to your AI agent (Codex, Claude Code, Antigravity, etc.):

> Read `~/.config/omarchy/plugins/sphyr.autoclicker/KEYBINDS.md` (or this repo's `KEYBINDS.md`) and add global Hyprland keybindings for Timeutil in `~/.config/hypr/bindings.lua`. Use `SUPER + ALT + C` to toggle the autoclicker and `SUPER + ALT + X` for emergency stop (or check for conflicts first with `omarchy menu keybindings --print`).

### Instructions for the AI Agent

1. **Check for existing keybind conflicts** first:
   ```bash
   omarchy menu keybindings --print
   ```
2. **Inspect** `~/.config/hypr/bindings.lua` (Omarchy v4 uses Lua `o.bind(...)`; older setups use `~/.config/hypr/bindings.conf` with Hyprland `bindd = ...`).
3. **Add the bindings** using Omarchy's helper (`o.bind`)—do **not** overwrite existing user overrides:
   ```lua
   -- Timeutil (sphyr.autoclicker)
   o.bind("SUPER + ALT + C", "Timeutil toggle clicker", "omarchy-shell sphyr-autoclicker toggle")
   o.bind("SUPER + ALT + X", "Timeutil stop clicker", "omarchy-shell sphyr-autoclicker stop")
   ```
   Optional extra bindings if the user wants them:
   ```lua
   o.bind("SUPER + ALT + T", "Timeutil open panel", "omarchy-shell sphyr.autoclicker toggle")
   ```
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
o.bind("SUPER + ALT + C", "Timeutil toggle clicker", "omarchy-shell sphyr-autoclicker toggle")
o.bind("SUPER + ALT + X", "Timeutil stop clicker", "omarchy-shell sphyr-autoclicker stop")
```

*(If your Omarchy installation uses `~/.config/hypr/bindings.conf` instead of Lua:)*
```ini
bindd = SUPER ALT, C, Timeutil toggle clicker, exec, omarchy-shell sphyr-autoclicker toggle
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
