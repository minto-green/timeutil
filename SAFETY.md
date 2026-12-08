# Session Lock & Safety Behavior

Timeutil separates **synthetic mouse input** from **time utilities** so your desktop stays safe whenever your screen locks.

## What Happens When Your Session Locks

- **Autoclicker stops immediately**: Any active click loop or delayed start is halted, queued helper commands are cleared, and any pressed mouse button is released.
- **New click requests are blocked while locked**: Starting the autoclicker, triggering a single click, moving the cursor to fixed `(X, Y)` coordinates, or picking coordinates are all rejected unless the session is unlocked (`shell.sessionLocked === false`).
- **No automatic replay on unlock**: Once you unlock your screen, the autoclicker does **not** resume automatically—preventing unexpected clicks after unlocking. Press `SUPER + F1`, right-click the bar pill, or press **Start** in the panel to re-enable it.

## What Keeps Running Across Lock & Unlock

Your timers do **not** stop or reset when the screen locks:
- **Countdown**: Continues counting down and still sends its notification/chime at zero.
- **Remind Every**: Continues firing scheduled reminders and chimes.
- **Alarms**: Continues checking wall-clock time and rings/notifies on schedule.
- **Timer (Stopwatch)**: Continues tracking elapsed time and keeps recorded laps.

*(If a Countdown `Start Autoclicker`, Alarm `Start Clicker`, or Reminder `Also Click 1x` trigger fires while the screen is locked, its notification and chime still fire normally, while the click action itself is dropped.)*
