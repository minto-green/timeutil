import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "AutoclickerModel.js" as M

// Background engine for sphyr.autoclicker.
// Coordinates the uinput clicker helper process, Countdown, Remind Every, and Stopwatch.
Item {
  id: root

  property var shell: null
  property var manifest: null
  property string omarchyPath: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"

  readonly property string pluginId: "sphyr.autoclicker"
  readonly property string sourceDir: {
    if (manifest && manifest.__sourceDir)
      return String(manifest.__sourceDir).replace(/^file:\/\//, "").replace(/\/$/, "")
    return String(Qt.resolvedUrl(".")).replace(/^file:\/\//, "").replace(/\/$/, "")
  }
  readonly property string helperPath: sourceDir ? (sourceDir + "/bin/autoclicker-helper") : ""
  readonly property string buildScriptPath: sourceDir ? (sourceDir + "/src/build.sh") : ""
  readonly property string stateIoPath: sourceDir ? (sourceDir + "/state-io") : ""

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var barLayoutConfig: shell && shell.barConfig ? ({ bar: shell.barConfig }) : null
  readonly property var entry: M.findEntry(barLayoutConfig, pluginId)
  property var overrideEntry: ({})
  onEntryChanged: overrideEntry = ({})
  readonly property var config: {
    var base = M.config(entry)
    if (overrideEntry) {
      for (var k in overrideEntry) base[k] = overrideEntry[k]
    }
    return base
  }
  onConfigChanged: {
    if (!config.sound && chimeActive) stopChime()
  }

  function applySetting(name, value) {
    var next = ({})
    for (var k in overrideEntry) next[k] = overrideEntry[k]
    next[name] = value
    overrideEntry = next
  }

  // ---- Helper status & autoclicker state
  property bool helperChecked: false
  property bool helperAvailable: false
  property bool helperBuildAttempted: false
  property string helperError: ""
  property bool helperReady: false
  property string pendingHelperCmd: ""

  property string hotkeyCombo: "SUPER + F1"
  property string hotkeyStatus: "idle" // idle | active | conflict
  property string hotkeyDetail: ""
  property string _boundHotkeyCombo: ""
  property bool _hotkeyOwnedDynamically: false
  property string _pendingBindCombo: ""
  property string _pendingUnbindCombo: ""

  property string clickerPhase: "idle" // idle | delay | clicking
  property string rateMode: "interval" // cps | interval
  property int cps: 10
  property int intervalValue: 1
  property string intervalUnit: "s"    // ms | s | m | h
  property string mouseButton: "left"  // left | right | middle
  property bool doubleClick: false
  property string stopMode: "infinite" // infinite | count | countdown
  property int maxClicks: 500
  property int delaySeconds: 3
  property real delayPlannedMs: 0
  property real delayRemainingMs: 0
  property int clickCount: 0
  property real clickStartedAt: 0
  property real clickElapsedMs: 0
  property string positionMode: "cursor" // cursor | fixed
  property int fixedX: 0
  property int fixedY: 0
  property int pickCountdown: 0

  readonly property int effectiveIntervalMs: M.rateToIntervalMs(rateMode, cps, intervalValue, intervalUnit)
  readonly property string rateSummary: M.formatRateSummary(rateMode, cps, intervalValue, intervalUnit)
  readonly property bool clickerActive: clickerPhase !== "idle"
  readonly property real clickerProgress: {
    if (clickerPhase === "delay" && delayPlannedMs > 0) {
      return Math.min(1, Math.max(0, 1 - delayRemainingMs / delayPlannedMs))
    }
    if (clickerPhase === "clicking" && stopMode === "count" && maxClicks > 0) {
      return Math.min(1, Math.max(0, clickCount / maxClicks))
    }
    if (clickerPhase === "clicking" && stopMode === "countdown" && countdownPlannedMs > 0) {
      return countdownProgress
    }
    return clickerPhase === "clicking" ? 1 : 0
  }

  // ---- Countdown state
  property int countdownHours: 0
  property int countdownMinutes: 5
  property int countdownSeconds: 0
  property string countdownLink: "none" // none | start_clicker | stop_clicker
  property real countdownPlannedMs: 300000
  property real countdownRemainingMs: 300000
  property real countdownEndsAt: 0
  property bool countdownRunning: false
  property bool countdownPaused: false
  readonly property bool countdownActive: countdownRunning || countdownPaused
  readonly property real countdownProgress: countdownPlannedMs > 0
    ? Math.min(1, Math.max(0, 1 - countdownRemainingMs / countdownPlannedMs)) : 0
  readonly property string countdownClock: M.formatCountdownMs(
    countdownActive ? countdownRemainingMs : M.durationToMs(countdownHours, countdownMinutes, countdownSeconds)
  )

  // ---- Remind Every state
  property int reminderValue: 15
  property string reminderUnit: "m" // s | m | h
  property string reminderMessage: "Time check!"
  property bool reminderClickAlso: false
  property bool reminderRunning: false
  property bool reminderPaused: false
  property real reminderIntervalMs: 900000
  property real reminderRemainingMs: 900000
  property real reminderNextAt: 0
  property int reminderFiredCount: 0
  readonly property bool reminderActive: reminderRunning || reminderPaused
  readonly property real reminderProgress: reminderIntervalMs > 0
    ? Math.min(1, Math.max(0, 1 - reminderRemainingMs / reminderIntervalMs)) : 0
  readonly property string reminderClock: M.formatCountdownMs(
    reminderActive ? reminderRemainingMs : M.unitToMs(reminderValue, reminderUnit)
  )

  // ---- Stopwatch (Timer) state
  property bool stopwatchRunning: false
  property real stopwatchStartedAt: 0
  property real stopwatchAccumulatedMs: 0
  property real stopwatchElapsedMs: 0
  property var stopwatchLaps: []
  readonly property bool stopwatchActive: stopwatchRunning || stopwatchElapsedMs > 0
  readonly property string stopwatchClock: M.formatStopwatch(stopwatchElapsedMs)
  readonly property real stopwatchProgress: ((stopwatchElapsedMs % 60000) / 60000)

  // ---- Alarms state
  property var alarms: []
  property int alarmsRevision: 0
  property int alarmTickEpoch: 0
  readonly property bool anyAlarmArmed: {
    var _r = alarmsRevision
    for (var i = 0; i < alarms.length; i++) {
      if (alarms[i] && alarms[i].enabled) return true
    }
    return false
  }
  readonly property var nextAlarm: {
    var _r = alarmsRevision
    var _t = alarmTickEpoch
    return M.nextAlarmInfo(alarms, new Date())
  }

  // ---- Chime & persistence state
  property bool chimeActive: false
  property string chimePath: ""
  property int chimeRemaining: 0
  property bool hydrated: false
  property string readBuffer: ""

  function now() { return Date.now() }

  readonly property bool sessionUnlocked: M.isSessionKnownUnlocked(root.shell)

  function sessionKnownUnlocked() {
    return M.isSessionKnownUnlocked(root.shell)
  }

  function clearQueuedInput() {
    pendingHelperCmd = ""
    delayedFixedStart.stop()
    delayedFixedStart.cmd = ""
    if (pickCountdown > 0) {
      pickTimer.stop()
      pickCountdown = 0
    }
  }

  function enforceLockGuard() {
    if (!sessionKnownUnlocked()) {
      clearQueuedInput()
      stopClicker()
    }
  }

  // ------------------------------------------------------------------ helper IPC

  function sendHelper(cmdLine) {
    var decision = M.planInputRequest(root.shell, helperReady, helperProc.running)
    if (!decision.allowed) {
      clearQueuedInput()
      return false
    }
    if (!helperAvailable || !helperPath) return false
    if (decision.action === "dispatch_now") {
      helperIdleTimer.stop()
      helperProc.write(cmdLine + "\n")
      return true
    }
    pendingHelperCmd = cmdLine
    if (!helperProc.running) {
      helperReady = false
      helperProc.stdinEnabled = true
      helperProc.running = true
    }
    return true
  }

  function startClicker(minDelayMs) {
    if (!sessionKnownUnlocked()) {
      clearQueuedInput()
      return false
    }
    if (!helperAvailable) {
      helperCheckProc.running = true
      return false
    }
    stopChime()
    if (stopMode === "countdown" && !countdownActive) {
      countdownLink = "stop_clicker"
      startCountdown()
    }
    if (positionMode === "fixed") {
      Quickshell.execDetached(["hyprctl", "dispatch", "movecursor", String(fixedX), String(fixedY)])
    }
    var interval = effectiveIntervalMs
    var maxN = stopMode === "count" ? Math.max(1, maxClicks) : 0
    var delayMs = Math.max(0, delaySeconds) * 1000
    if (minDelayMs !== undefined && Number(minDelayMs) > delayMs) {
      delayMs = Math.round(Number(minDelayMs))
    }
    var dbl = doubleClick ? 1 : 0
    clickCount = 0
    clickElapsedMs = 0
    clickStartedAt = now()
    clickerPhase = delayMs > 0 ? "delay" : "clicking"
    delayPlannedMs = delayMs
    delayRemainingMs = delayMs

    var cmd = "START " + interval + " " + mouseButton + " " + dbl + " " + maxN + " " + delayMs
    if (positionMode === "fixed") {
      delayedFixedStart.cmd = cmd
      delayedFixedStart.restart()
    } else {
      sendHelper(cmd)
    }
    persist()
    return true
  }

  // Starting from the panel UI enforces a brief grace delay when delaySeconds == 0
  // so clicking the Start button never immediately clicks Stop under the cursor.
  function startClickerFromUi() {
    return startClicker(2000)
  }

  function stopClicker() {
    clearQueuedInput()
    if (helperProc.running && helperReady) {
      helperProc.write("STOP\n")
      helperIdleTimer.restart()
    }
    if (clickerPhase !== "idle") {
      clickerPhase = "idle"
      delayPlannedMs = 0
      delayRemainingMs = 0
    }
  }

  function toggleClicker() {
    if (clickerActive) stopClicker()
    else startClicker()
  }

  function resetClickCounter() {
    if (clickerActive) return
    clickCount = 0
    clickElapsedMs = 0
  }

  function triggerSingleClick() {
    if (!sessionKnownUnlocked()) {
      clearQueuedInput()
      return false
    }
    if (!helperAvailable) return false
    if (positionMode === "fixed") {
      Quickshell.execDetached(["hyprctl", "dispatch", "movecursor", String(fixedX), String(fixedY)])
    }
    return sendHelper("CLICK " + mouseButton + " " + (doubleClick ? 1 : 0))
  }

  function startPickCoordinate() {
    if (!sessionKnownUnlocked()) return
    if (pickCountdown > 0) return
    pickCountdown = 3
    pickTimer.restart()
  }

  function setPositionMode(mode) {
    positionMode = mode === "fixed" ? "fixed" : "cursor"
    persist()
  }

  function setRateMode(mode) {
    rateMode = mode === "interval" ? "interval" : "cps"
    persist()
  }

  function setCps(val) {
    cps = M.clampInt(val, 1, 100, 10)
    persist()
  }

  function setIntervalValue(val) {
    intervalValue = M.clampInt(val, 1, 999999, 500)
    persist()
  }

  function setIntervalUnit(unit) {
    if (["ms", "s", "m", "h"].indexOf(unit) >= 0) {
      intervalUnit = unit
      persist()
    }
  }

  function setMouseButton(btn) {
    if (["left", "right", "middle"].indexOf(btn) >= 0) {
      mouseButton = btn
      persist()
    }
  }

  function setDoubleClick(dbl) {
    doubleClick = !!dbl
    persist()
  }

  function setStopMode(mode) {
    if (["infinite", "count", "countdown"].indexOf(mode) >= 0) {
      stopMode = mode
      persist()
    }
  }

  function setMaxClicks(val) {
    maxClicks = M.clampInt(val, 1, 1000000, 500)
    persist()
  }

  function setDelaySeconds(val) {
    delaySeconds = M.clampInt(val, 0, 3600, 0)
    persist()
  }

  function setFixedCoords(x, y) {
    fixedX = M.clampInt(x, 0, 32768, 0)
    fixedY = M.clampInt(y, 0, 32768, 0)
    persist()
  }

  function setHotkeyCombo(combo) {
    var next = M.normalizeHotkey(combo)
    if (next === hotkeyCombo && hotkeyStatus !== "idle") return
    hotkeyCombo = next
    persist()
    syncHotkey()
  }

  function syncHotkey() {
    if (_hotkeyOwnedDynamically && _boundHotkeyCombo && _boundHotkeyCombo !== hotkeyCombo) {
      _pendingUnbindCombo = _boundHotkeyCombo
      _boundHotkeyCombo = ""
      _hotkeyOwnedDynamically = false
      if (!hotkeyUnbindProc.running) hotkeyUnbindProc.running = true
    }
    if (hotkeyCombo === "off") {
      hotkeyStatus = "idle"
      hotkeyDetail = ""
      return
    }
    if (!hotkeyBindsProc.running) hotkeyBindsProc.running = true
  }

  function evaluateBindsAndBind(rawJson) {
    var meta = M.hotkeyMeta(hotkeyCombo)
    if (!meta || meta.combo === "off") {
      hotkeyStatus = "idle"
      hotkeyDetail = ""
      return
    }
    var list = []
    try {
      list = JSON.parse(rawJson || "[]")
    } catch (e) {
      list = []
    }
    if (Array.isArray(list)) {
      for (var i = 0; i < list.length; i++) {
        var b = list[i]
        if (!b || b.mouse) continue
        var mod = (Number(b.modmask || 0)) & ~2
        var bKey = String(b.key || "").toUpperCase()
        if (mod === meta.modmask && bKey === meta.key) {
          var desc = String(b.description || "")
          if (desc === "Timeutil toggle clicker") {
            hotkeyStatus = "active"
            hotkeyDetail = meta.label
            _boundHotkeyCombo = meta.combo
            return
          }
          hotkeyStatus = "conflict"
          hotkeyDetail = M.sanitizePlainText(desc || b.dispatcher || "In use", 40)
          return
        }
      }
    }
    _pendingBindCombo = meta.combo
    if (!hotkeyBindProc.running) hotkeyBindProc.running = true
  }

  // ------------------------------------------------------------------ countdown

  function setCountdownParts(h, m, s) {
    countdownHours = M.clampInt(h, 0, 23, 0)
    countdownMinutes = M.clampInt(m, 0, 59, 0)
    countdownSeconds = M.clampInt(s, 0, 59, 0)
    if (!countdownActive) {
      var ms = M.durationToMs(countdownHours, countdownMinutes, countdownSeconds)
      countdownPlannedMs = ms
      countdownRemainingMs = ms
    }
    persist()
  }

  function applyCountdownPresetSeconds(sec) {
    var s = M.clampInt(sec, 1, 86399, 60)
    var h = Math.floor(s / 3600)
    var m = Math.floor((s % 3600) / 60)
    var rem = s % 60
    countdownHours = h
    countdownMinutes = m
    countdownSeconds = rem
    countdownPlannedMs = s * 1000
    countdownRemainingMs = s * 1000
    countdownRunning = false
    countdownPaused = false
    persist()
  }

  function setCountdownLink(link) {
    if (["none", "start_clicker", "stop_clicker"].indexOf(link) >= 0) {
      countdownLink = link
      persist()
    }
  }

  function startCountdown(overrideSec) {
    stopChime()
    if (overrideSec !== undefined && Number(overrideSec) > 0) {
      applyCountdownPresetSeconds(Number(overrideSec))
    }
    var ms = countdownPaused && countdownRemainingMs > 0
      ? countdownRemainingMs
      : M.durationToMs(countdownHours, countdownMinutes, countdownSeconds)
    if (ms <= 0) ms = 1000
    if (!countdownPaused) countdownPlannedMs = ms
    countdownRemainingMs = ms
    countdownEndsAt = now() + ms
    countdownRunning = true
    countdownPaused = false
  }

  function pauseCountdown() {
    if (!countdownRunning) return
    countdownRemainingMs = Math.max(0, countdownEndsAt - now())
    countdownRunning = false
    countdownPaused = true
  }

  function toggleCountdown() {
    if (countdownRunning) pauseCountdown()
    else startCountdown()
  }

  function resetCountdown() {
    stopChime()
    countdownRunning = false
    countdownPaused = false
    countdownPlannedMs = M.durationToMs(countdownHours, countdownMinutes, countdownSeconds)
    countdownRemainingMs = countdownPlannedMs
  }

  function completeCountdown() {
    countdownRunning = false
    countdownPaused = false
    countdownRemainingMs = 0
    var durStr = M.formatShortDuration(countdownPlannedMs)
    var body = strings.t("countdown.done.body").arg(durStr)

    if (countdownLink === "start_clicker") {
      if (!clickerActive) startClicker()
      body = strings.t("countdown.done.started")
    } else if (countdownLink === "stop_clicker") {
      if (clickerActive) stopClicker()
      body = strings.t("countdown.done.stopped")
    }

    notify(strings.t("countdown.done.title"), body, "󰀠")
    startChime(omarchySound("complete.oga"), 3)
  }

  // ------------------------------------------------------------------ remind every

  function setReminderConfig(val, unit, msg, clickAlso) {
    reminderValue = M.clampInt(val, 1, 999, 15)
    if (["s", "m", "h"].indexOf(unit) >= 0) reminderUnit = unit
    if (msg !== undefined) {
      reminderMessage = M.sanitizePlainText(msg, 120) || "Time check!"
    }
    if (clickAlso !== undefined) reminderClickAlso = !!clickAlso
    if (!reminderActive) {
      reminderIntervalMs = M.unitToMs(reminderValue, reminderUnit)
      reminderRemainingMs = reminderIntervalMs
    }
    persist()
  }

  function startReminder() {
    stopChime()
    var interval = M.unitToMs(reminderValue, reminderUnit)
    reminderIntervalMs = interval
    if (reminderPaused && reminderRemainingMs > 0) {
      reminderNextAt = now() + reminderRemainingMs
    } else {
      reminderFiredCount = 0
      reminderRemainingMs = interval
      reminderNextAt = now() + interval
    }
    reminderRunning = true
    reminderPaused = false
  }

  function pauseReminder() {
    if (!reminderRunning) return
    reminderRemainingMs = Math.max(0, reminderNextAt - now())
    reminderRunning = false
    reminderPaused = true
  }

  function stopReminder() {
    stopChime()
    reminderRunning = false
    reminderPaused = false
    reminderIntervalMs = M.unitToMs(reminderValue, reminderUnit)
    reminderRemainingMs = reminderIntervalMs
  }

  function toggleReminder() {
    if (reminderRunning) pauseReminder()
    else startReminder()
  }

  function fireReminder(t) {
    reminderFiredCount += 1
    var interval = Math.max(1000, M.unitToMs(reminderValue, reminderUnit))
    reminderIntervalMs = interval
    while (reminderNextAt <= t) reminderNextAt += interval
    reminderRemainingMs = Math.max(0, reminderNextAt - t)

    var cleanMsg = M.sanitizePlainText(reminderMessage, 120) || strings.t("remind.notif.title")
    notify(strings.t("remind.notif.title"), cleanMsg, "󰂞")
    startChime(omarchySound("bell.oga"), 2)
    if (reminderClickAlso) triggerSingleClick()
  }

  // ------------------------------------------------------------------ stopwatch

  function startStopwatch() {
    if (stopwatchRunning) return
    stopwatchStartedAt = now()
    stopwatchRunning = true
  }

  function pauseStopwatch() {
    if (!stopwatchRunning) return
    stopwatchAccumulatedMs += Math.max(0, now() - stopwatchStartedAt)
    stopwatchElapsedMs = stopwatchAccumulatedMs
    stopwatchRunning = false
  }

  function toggleStopwatch() {
    if (stopwatchRunning) pauseStopwatch()
    else startStopwatch()
  }

  function lapStopwatch() {
    if (!stopwatchActive) return
    var current = stopwatchRunning
      ? (stopwatchAccumulatedMs + Math.max(0, now() - stopwatchStartedAt))
      : stopwatchElapsedMs
    var prevTotal = stopwatchLaps.length > 0 ? stopwatchLaps[0].totalMs : 0
    var entry = {
      lap: stopwatchLaps.length + 1,
      totalMs: current,
      splitMs: Math.max(0, current - prevTotal)
    }
    var next = [entry].concat(stopwatchLaps)
    if (next.length > 30) next = next.slice(0, 30)
    stopwatchLaps = next
  }

  function resetStopwatch() {
    stopwatchRunning = false
    stopwatchAccumulatedMs = 0
    stopwatchElapsedMs = 0
    stopwatchLaps = []
  }

  // ------------------------------------------------------------------ alarms

  function addAlarm(hour, minute, label, repeat, action) {
    var entry = M.normalizeAlarm({
      id: "al_" + String(now()) + "_" + String(alarms.length),
      hour: hour,
      minute: minute,
      label: label,
      repeat: repeat === "daily" ? "daily" : "once",
      enabled: true,
      action: action || "none",
      lastFiredKey: ""
    }, alarms.length)
    var next = alarms.slice()
    next.push(entry)
    alarms = M.cloneAlarms(next)
    alarmsRevision += 1
    alarmTickEpoch += 1
    persist()
    return entry.id
  }

  function toggleAlarm(id) {
    var next = []
    var changed = false
    for (var i = 0; i < alarms.length; i++) {
      var a = alarms[i]
      if (a.id === id) {
        var copy = M.normalizeAlarm(a, i)
        copy.enabled = !copy.enabled
        copy.lastFiredKey = ""
        next.push(copy)
        changed = true
      } else {
        next.push(a)
      }
    }
    if (changed) {
      alarms = M.cloneAlarms(next)
      alarmsRevision += 1
      alarmTickEpoch += 1
      persist()
    }
  }

  function deleteAlarm(id) {
    var next = []
    var changed = false
    for (var i = 0; i < alarms.length; i++) {
      if (alarms[i].id === id) changed = true
      else next.push(alarms[i])
    }
    if (changed) {
      alarms = M.cloneAlarms(next)
      alarmsRevision += 1
      alarmTickEpoch += 1
      persist()
    }
  }

  function checkAlarms() {
    alarmTickEpoch += 1
    if (!anyAlarmArmed) return
    var d = new Date()
    var h = d.getHours()
    var m = d.getMinutes()
    var mKey = M.localMinuteKey(d)
    var changed = false
    var next = []

    for (var i = 0; i < alarms.length; i++) {
      var a = M.normalizeAlarm(alarms[i], i)
      if (a.enabled && a.hour === h && a.minute === m && a.lastFiredKey !== mKey) {
        a.lastFiredKey = mKey
        if (a.repeat === "once") a.enabled = false
        changed = true

        if (a.action === "start_clicker" && !clickerActive) startClicker()
        else if (a.action === "stop_clicker" && clickerActive) stopClicker()

        var timeStr = M.formatAlarmTime(a.hour, a.minute)
        var body = timeStr + " — " + a.label
        notify(strings.t("alarm.ringing.title"), body, "󰀠")
        startChime(omarchySound("alarm-clock-elapsed.oga"), 6)
      }
      next.push(a)
    }

    if (changed) {
      alarms = M.cloneAlarms(next)
      alarmsRevision += 1
      persist()
    }
  }

  function stopAll() {
    stopClicker()
    stopChime()
  }

  // ------------------------------------------------------------------ sound & notifications

  function omarchySound(filename) {
    return "/usr/share/sounds/freedesktop/stereo/" + filename
  }

  function startChime(path, repeats) {
    if (!config.sound || !path) return
    stopChime()
    chimePath = path
    chimeRemaining = Math.max(0, (Number(repeats) || 2) - 1)
    chimeActive = true
    chimePlayer.running = true
  }

  function stopChime() {
    chimeActive = false
    chimeRemaining = 0
    chimeGapTimer.stop()
    if (chimePlayer.running) {
      chimePlayer.signal(15)
      chimePlayer.running = false
    }
  }

  function notify(title, body, glyph) {
    if (!config.notify) return
    var safeTitle = M.sanitizePlainText(title, 80)
    var safeBody = M.sanitizePlainText(body, 140)
    if (!safeTitle) return
    Quickshell.execDetached([
      omarchyPath + "/bin/omarchy-notification-send",
      "--app-name", "sphyr-autoclicker",
      "-g", glyph || "󰳽",
      "-u", "normal",
      safeTitle,
      safeBody
    ])
  }

  // ------------------------------------------------------------------ tick & processes

  function tick() {
    var t = now()
    if (clickerPhase === "clicking") {
      clickElapsedMs = Math.max(0, t - clickStartedAt)
    }
    if (countdownRunning) {
      var left = countdownEndsAt - t
      if (left <= 0) {
        completeCountdown()
      } else {
        countdownRemainingMs = left
      }
    }
    if (reminderRunning) {
      if (t >= reminderNextAt) {
        fireReminder(t)
      } else {
        reminderRemainingMs = Math.max(0, reminderNextAt - t)
      }
    }
    if (stopwatchRunning) {
      stopwatchElapsedMs = stopwatchAccumulatedMs + Math.max(0, t - stopwatchStartedAt)
    }
  }

  Timer {
    id: tickTimer
    interval: 100
    repeat: true
    running: root.clickerPhase === "clicking" || root.countdownRunning || root.reminderRunning || root.stopwatchRunning
    triggeredOnStart: true
    onTriggered: root.tick()
  }

  Timer {
    id: alarmTimer
    interval: 1000
    repeat: true
    running: root.anyAlarmArmed
    triggeredOnStart: true
    onTriggered: root.checkAlarms()
  }

  Timer {
    id: delayedFixedStart
    property string cmd: ""
    interval: 25
    repeat: false
    onTriggered: {
      var nextCmd = cmd
      cmd = ""
      if (!root.sessionKnownUnlocked() || !root.clickerActive || !nextCmd) {
        root.clearQueuedInput()
        if (!root.sessionKnownUnlocked()) root.stopClicker()
        return
      }
      root.sendHelper(nextCmd)
    }
  }

  Timer {
    id: helperIdleTimer
    interval: 8000
    repeat: false
    onTriggered: {
      if (!root.clickerActive && helperProc.running && helperReady) {
        helperProc.write("QUIT\n")
      }
    }
  }

  Timer {
    id: pickTimer
    interval: 1000
    repeat: true
    onTriggered: {
      if (!root.sessionKnownUnlocked()) {
        pickTimer.stop()
        root.pickCountdown = 0
        return
      }
      if (root.pickCountdown > 1) {
        root.pickCountdown -= 1
      } else {
        pickTimer.stop()
        root.pickCountdown = 0
        cursorPosProc.running = true
      }
    }
  }

  Process {
    id: hotkeyBindsProc
    command: ["hyprctl", "-j", "binds"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.evaluateBindsAndBind(text)
    }
  }

  Process {
    id: hotkeyBindProc
    command: {
      var c = M.hotkeyMeta(root._pendingBindCombo).combo
      if (c === "off") return ["true"]
      return ["hyprctl", "eval", 'o.bind("' + c + '", "Timeutil toggle clicker", "omarchy-shell sphyr-autoclicker toggle")']
    }
    onExited: function(code) {
      var c = root._pendingBindCombo
      root._pendingBindCombo = ""
      if (code === 0 && c && c !== "off") {
        root._boundHotkeyCombo = c
        root._hotkeyOwnedDynamically = true
        root.hotkeyStatus = "active"
        root.hotkeyDetail = M.hotkeyMeta(c).label
      } else {
        root.hotkeyStatus = "conflict"
        root.hotkeyDetail = "Bind failed"
      }
    }
  }

  Process {
    id: hotkeyUnbindProc
    command: {
      var c = M.hotkeyMeta(root._pendingUnbindCombo).combo
      if (c === "off") return ["true"]
      return ["hyprctl", "eval", 'hl.unbind("' + c + '")']
    }
    onExited: {
      root._pendingUnbindCombo = ""
    }
  }

  Process {
    id: cursorPosProc
    command: ["hyprctl", "cursorpos"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parts = String(text || "").trim().split(",")
        if (parts.length >= 2) {
          var x = parseInt(parts[0].trim(), 10)
          var y = parseInt(parts[1].trim(), 10)
          if (isFinite(x) && isFinite(y)) {
            root.fixedX = M.clampInt(x, 0, 32768, 0)
            root.fixedY = M.clampInt(y, 0, 32768, 0)
            root.positionMode = "fixed"
            root.persist()
          }
        }
      }
    }
  }

  Process {
    id: helperBuildProc
    command: root.buildScriptPath ? ["bash", root.buildScriptPath] : ["false"]
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var msg = M.sanitizePlainText(text, 120)
        if (msg) root.helperError = msg
      }
    }
    onExited: function(code) {
      if (code === 0) {
        root.helperError = ""
        helperCheckProc.running = true
      } else if (!root.helperError) {
        root.helperError = "Run src/build.sh (gcc required)"
      }
    }
  }

  Process {
    id: helperCheckProc
    command: root.helperPath ? [root.helperPath, "--check"] : ["false"]
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var msg = M.sanitizePlainText(text, 120)
        if (msg) root.helperError = msg
      }
    }
    onExited: function(code) {
      if (code !== 0 && !root.helperBuildAttempted && root.buildScriptPath) {
        root.helperBuildAttempted = true
        helperBuildProc.running = true
        return
      }
      root.helperChecked = true
      root.helperAvailable = (code === 0)
      if (code === 0) root.helperError = ""
    }
  }

  Process {
    id: helperProc
    command: root.helperPath ? [root.helperPath] : ["false"]
    stdinEnabled: true
    stdout: SplitParser {
      onRead: function(line) {
        var s = String(line || "").trim()
        if (!s) return
        if (s === "READY") {
          root.helperReady = true
          if (!root.sessionKnownUnlocked()) {
            root.clearQueuedInput()
            root.stopClicker()
            return
          }
          if (root.pendingHelperCmd !== "") {
            var cmd = root.pendingHelperCmd
            root.pendingHelperCmd = ""
            helperProc.write(cmd + "\n")
          }
          return
        }
        if (s.indexOf("DELAY ") === 0) {
          root.clickerPhase = "delay"
          root.delayRemainingMs = Math.max(0, Number(s.slice(6)) || 0)
          return
        }
        if (s === "STARTED") {
          root.clickerPhase = "clicking"
          root.delayRemainingMs = 0
          root.clickStartedAt = root.now()
          return
        }
        if (s.indexOf("COUNT ") === 0) {
          root.clickCount = Math.max(0, parseInt(s.slice(6), 10) || 0)
          return
        }
        if (s.indexOf("DONE ") === 0) {
          var reason = s.slice(5)
          root.clickerPhase = "idle"
          root.delayRemainingMs = 0
          helperIdleTimer.restart()
          if (reason === "max_clicks") {
            root.notify(
              strings.t("clicker.title"),
              strings.tn("clicks.count", root.clickCount).arg(Commons.I18n.formatNumber(root.clickCount)),
              "󰳽"
            )
          }
          return
        }
        if (s.indexOf("ERR ") === 0) {
          root.helperError = M.sanitizePlainText(s.slice(4), 120)
          root.clickerPhase = "idle"
          root.delayRemainingMs = 0
        }
      }
    }
    onExited: function(code) {
      root.helperReady = false
      root.pendingHelperCmd = ""
      if (root.clickerPhase !== "idle") {
        root.clickerPhase = "idle"
        root.delayRemainingMs = 0
      }
      if (code !== 0 && !root.helperError) {
        root.helperError = "helper exited (" + code + ")"
      }
    }
  }

  Process {
    id: chimePlayer
    command: ["bash", "-c", 'command -v pw-play >/dev/null 2>&1 && exec pw-play --volume=0.85 "$1" || exec paplay "$1"', "_", root.chimePath]
    onExited: function() {
      if (root.chimeActive && root.chimeRemaining > 0 && root.config.sound) {
        chimeGapTimer.restart()
      } else {
        root.chimeActive = false
        root.chimeRemaining = 0
      }
    }
  }

  Timer {
    id: chimeGapTimer
    interval: 450
    repeat: false
    onTriggered: {
      if (!root.chimeActive || root.chimeRemaining <= 0 || !root.config.sound) {
        root.stopChime()
        return
      }
      if (!chimePlayer.running) {
        root.chimeRemaining -= 1
        chimePlayer.running = true
      }
    }
  }

  // ------------------------------------------------------------------ persistence

  Process {
    id: stateReader
    command: root.stateIoPath ? ["/usr/bin/python3", root.stateIoPath, "--read"] : ["false"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.readBuffer = text
    }
    onExited: function(code) {
      root.hydrate(code === 0 ? root.readBuffer : "")
      root.readBuffer = ""
    }
  }

  Process {
    id: stateWriter
    property string payload: ""
    property string pendingPayload: ""
    command: root.stateIoPath ? ["/usr/bin/python3", root.stateIoPath, "--write"] : ["false"]
    onStarted: {
      if (stdinEnabled) {
        write(payload)
        payload = ""
        stdinEnabled = false
      }
    }
    onExited: function(code) {
      if (code === 0 && pendingPayload !== "") {
        var next = pendingPayload
        pendingPayload = ""
        root.enqueueWrite(next)
      } else {
        pendingPayload = ""
      }
    }
  }

  function hydrate(raw) {
    if (hydrated) return
    var s = M.parseState(raw)
    hydrated = true
    hotkeyCombo = s.hotkeyCombo
    rateMode = s.rateMode
    cps = s.cps
    intervalValue = s.intervalValue
    intervalUnit = s.intervalUnit
    mouseButton = s.mouseButton
    doubleClick = s.doubleClick
    stopMode = s.stopMode
    maxClicks = s.maxClicks
    delaySeconds = s.delaySeconds
    positionMode = s.positionMode
    fixedX = s.fixedX
    fixedY = s.fixedY
    countdownHours = s.countdownHours
    countdownMinutes = s.countdownMinutes
    countdownSeconds = s.countdownSeconds
    countdownLink = s.countdownLink
    countdownPlannedMs = M.durationToMs(countdownHours, countdownMinutes, countdownSeconds)
    countdownRemainingMs = countdownPlannedMs
    reminderValue = s.reminderValue
    reminderUnit = s.reminderUnit
    reminderMessage = s.reminderMessage
    reminderClickAlso = s.reminderClickAlso
    reminderIntervalMs = M.unitToMs(reminderValue, reminderUnit)
    reminderRemainingMs = reminderIntervalMs
    alarms = M.cloneAlarms(s.alarms)
    alarmsRevision += 1
    alarmTickEpoch += 1
    syncHotkey()
  }

  function enqueueWrite(payload) {
    if (!hydrated || !stateIoPath) return
    if (stateWriter.running) {
      stateWriter.pendingPayload = payload
      return
    }
    stateWriter.payload = payload
    stateWriter.stdinEnabled = true
    stateWriter.running = true
  }

  function persist() {
    if (!hydrated) return
    var out = {
      version: 1,
      hotkeyCombo: hotkeyCombo,
      rateMode: rateMode,
      cps: cps,
      intervalValue: intervalValue,
      intervalUnit: intervalUnit,
      mouseButton: mouseButton,
      doubleClick: doubleClick,
      stopMode: stopMode,
      maxClicks: maxClicks,
      delaySeconds: delaySeconds,
      positionMode: positionMode,
      fixedX: fixedX,
      fixedY: fixedY,
      countdownHours: countdownHours,
      countdownMinutes: countdownMinutes,
      countdownSeconds: countdownSeconds,
      countdownLink: countdownLink,
      reminderValue: reminderValue,
      reminderUnit: reminderUnit,
      reminderMessage: reminderMessage,
      reminderClickAlso: reminderClickAlso,
      alarms: alarms
    }
    enqueueWrite(JSON.stringify(out))
  }

  onShellChanged: enforceLockGuard()

  Connections {
    target: root.shell
    function onSessionLockedChanged() {
      root.enforceLockGuard()
    }
  }

  Component.onCompleted: {
    Qt.callLater(function() {
      if (root.helperPath) helperCheckProc.running = true
      if (root.stateIoPath) stateReader.running = true
      else root.hydrate("")
    })
  }

  Component.onDestruction: {
    if (helperProc.running && helperReady) {
      helperProc.write("STOP\nQUIT\n")
    }
    if (_hotkeyOwnedDynamically && _boundHotkeyCombo && _boundHotkeyCombo !== "off") {
      Quickshell.execDetached(["hyprctl", "eval", 'hl.unbind("' + _boundHotkeyCombo + '")'])
    }
  }

  // ------------------------------------------------------------------ IPC

  function statusJson() {
    return JSON.stringify({
      helperChecked: helperChecked,
      helperAvailable: helperAvailable,
      helperError: helperError,
      sessionUnlocked: sessionUnlocked,
      hotkeyCombo: hotkeyCombo,
      hotkeyStatus: hotkeyStatus,
      hotkeyDetail: hotkeyDetail,
      helperPath: helperPath,
      hydrated: hydrated,
      clickerPhase: clickerPhase,
      clickCount: clickCount,
      rate: rateSummary,
      mouseButton: mouseButton,
      doubleClick: doubleClick,
      countdownRunning: countdownRunning,
      countdownClock: countdownClock,
      reminderRunning: reminderRunning,
      reminderClock: reminderClock,
      reminderFiredCount: reminderFiredCount,
      stopwatchRunning: stopwatchRunning,
      stopwatchClock: stopwatchClock,
      alarmsArmed: nextAlarm.armedCount,
      nextAlarmTime: nextAlarm.alarm ? M.formatAlarmTime(nextAlarm.alarm.hour, nextAlarm.alarm.minute) : ""
    })
  }

  IpcHandler {
    target: "sphyr-autoclicker"

    function status(): string { return root.statusJson() }
    function toggle(): string { root.toggleClicker(); return root.statusJson() }
    function start(): string { root.startClicker(); return root.statusJson() }
    function stop(): string { root.stopClicker(); return root.statusJson() }
    function clickOnce(): string { root.triggerSingleClick(); return root.statusJson() }
    function startCountdown(seconds: string): string {
      var n = Number(seconds)
      root.startCountdown(isFinite(n) && n > 0 ? n : undefined)
      return root.statusJson()
    }
    function pauseCountdown(): string { root.pauseCountdown(); return root.statusJson() }
    function stopCountdown(): string { root.resetCountdown(); return root.statusJson() }
    function startReminder(): string { root.startReminder(); return root.statusJson() }
    function stopReminder(): string { root.stopReminder(); return root.statusJson() }
    function toggleStopwatch(): string { root.toggleStopwatch(); return root.statusJson() }
    function resetStopwatch(): string { root.resetStopwatch(); return root.statusJson() }
    function alarmsList(): string { return JSON.stringify(root.alarms) }
    function addAlarm(hour: string, minute: string, label: string): string {
      root.addAlarm(Number(hour), Number(minute), label, "once", "none")
      return JSON.stringify(root.alarms)
    }
    function toggleAlarm(id: string): string { root.toggleAlarm(id); return JSON.stringify(root.alarms) }
    function deleteAlarm(id: string): string { root.deleteAlarm(id); return JSON.stringify(root.alarms) }
    function stopChime(): string { root.stopChime(); return root.statusJson() }
  }
}
