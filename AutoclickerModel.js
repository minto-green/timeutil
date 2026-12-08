.pragma library

function clampInt(val, min, max, fallback) {
  var n = Math.round(Number(val))
  if (!isFinite(n)) n = fallback
  if (n < min) return min
  if (n > max) return max
  return n
}

function sanitizePlainText(raw, maxLen) {
  var limit = maxLen && maxLen > 0 ? maxLen : 120
  var s = String(raw === undefined || raw === null ? "" : raw)
  s = s.replace(/[\u0000-\u001F\u007F]/g, " ")
  s = s.replace(/[<>]/g, "")
  s = s.replace(/\s+/g, " ").trim()
  if (s.length > limit) s = s.slice(0, limit)
  return s
}

function unitMultiplier(unit) {
  switch (String(unit || "s")) {
  case "ms": return 1
  case "s": return 1000
  case "m": return 60000
  case "h": return 3600000
  default: return 1000
  }
}

function unitToMs(value, unit) {
  var v = clampInt(value, 1, 999999, 1)
  var ms = v * unitMultiplier(unit)
  if (ms < 10) ms = 10
  if (ms > 86400000) ms = 86400000
  return ms
}

function rateToIntervalMs(rateMode, cps, intervalValue, intervalUnit) {
  if (String(rateMode) === "interval") {
    return unitToMs(intervalValue, intervalUnit)
  }
  var c = clampInt(cps, 1, 100, 10)
  return Math.max(10, Math.round(1000 / c))
}

function durationToMs(hours, minutes, seconds) {
  var h = clampInt(hours, 0, 23, 0)
  var m = clampInt(minutes, 0, 59, 0)
  var s = clampInt(seconds, 0, 59, 0)
  return (h * 3600 + m * 60 + s) * 1000
}

function pad2(n) {
  var v = Math.floor(Math.max(0, n))
  return v < 10 ? ("0" + v) : String(v)
}

function formatClock(ms, compactHours) {
  var totalSec = Math.ceil(Math.max(0, Number(ms) || 0) / 1000)
  var h = Math.floor(totalSec / 3600)
  var m = Math.floor((totalSec % 3600) / 60)
  var s = totalSec % 60
  if (h > 0 || !compactHours) {
    return pad2(h) + ":" + pad2(m) + ":" + pad2(s)
  }
  return pad2(m) + ":" + pad2(s)
}

function formatCountdownMs(ms) {
  return formatClock(ms, true)
}

function formatStopwatch(ms) {
  var clamped = Math.max(0, Number(ms) || 0)
  var tenths = Math.floor((clamped % 1000) / 100)
  var totalSec = Math.floor(clamped / 1000)
  var h = Math.floor(totalSec / 3600)
  var m = Math.floor((totalSec % 3600) / 60)
  var s = totalSec % 60
  return pad2(h) + ":" + pad2(m) + ":" + pad2(s) + "." + String(tenths)
}

function formatShortDuration(ms) {
  var totalSec = Math.ceil(Math.max(0, Number(ms) || 0) / 1000)
  if (totalSec < 60) return totalSec + "s"
  var m = Math.floor(totalSec / 60)
  var s = totalSec % 60
  if (m < 60) return s > 0 ? (m + "m " + s + "s") : (m + "m")
  var h = Math.floor(m / 60)
  var rm = m % 60
  return rm > 0 ? (h + "h " + rm + "m") : (h + "h")
}

function formatRateSummary(rateMode, cps, intervalValue, intervalUnit) {
  if (String(rateMode) === "interval") {
    var v = clampInt(intervalValue, 1, 999999, 1)
    var u = String(intervalUnit || "s")
    return v + u
  }
  return clampInt(cps, 1, 100, 10) + " CPS"
}

function findEntry(layoutConfig, pluginId) {
  if (!layoutConfig || !layoutConfig.bar || !layoutConfig.bar.layout) return null
  var sections = ["left", "centerBegin", "center", "centerEnd", "tray", "right"]
  for (var i = 0; i < sections.length; i++) {
    var arr = layoutConfig.bar.layout[sections[i]]
    if (!Array.isArray(arr)) continue
    for (var j = 0; j < arr.length; j++) {
      if (arr[j] && arr[j].id === pluginId) return arr[j]
    }
  }
  return null
}

function isSessionKnownUnlocked(shellObj) {
  return !!(shellObj && typeof shellObj === "object" && shellObj.sessionLocked === false)
}

function planInputRequest(shellObj, helperReady, helperRunning) {
  if (!isSessionKnownUnlocked(shellObj)) {
    return { allowed: false, action: "reject_and_clear" }
  }
  if (helperRunning && helperReady) {
    return { allowed: true, action: "dispatch_now" }
  }
  return { allowed: true, action: "queue_until_ready" }
}

function config(entry) {
  var e = entry && typeof entry === "object" ? entry : ({})
  return {
    notify: e.notify !== undefined ? !!e.notify : true,
    sound: e.sound !== undefined ? !!e.sound : true
  }
}

var HOTKEY_MAP = {
  "off": { combo: "off", label: "Off", modmask: -1, key: "", shortLabel: "IPC\nReady" },
  "SUPER + F1": { combo: "SUPER + F1", label: "SUPER+F1", modmask: 64, key: "F1", shortLabel: "SUPER\nF1" },
  "SUPER + F8": { combo: "SUPER + F8", label: "SUPER+F8", modmask: 64, key: "F8", shortLabel: "SUPER\nF8" },
  "F8": { combo: "F8", label: "F8", modmask: 0, key: "F8", shortLabel: "F8\nKey" }
}

function normalizeHotkey(combo) {
  var k = String(combo || "SUPER + F1")
  return HOTKEY_MAP[k] ? k : "SUPER + F1"
}

function hotkeyMeta(combo) {
  return HOTKEY_MAP[normalizeHotkey(combo)]
}

function defaultState() {
  return {
    version: 1,
    hotkeyCombo: "SUPER + F1",
    rateMode: "interval",
    cps: 10,
    intervalValue: 1,
    intervalUnit: "s",
    mouseButton: "left",
    doubleClick: false,
    stopMode: "infinite",
    maxClicks: 500,
    delaySeconds: 3,
    positionMode: "cursor",
    fixedX: 0,
    fixedY: 0,
    countdownHours: 0,
    countdownMinutes: 5,
    countdownSeconds: 0,
    countdownLink: "none",
    reminderValue: 15,
    reminderUnit: "m",
    reminderMessage: "Time check!",
    reminderClickAlso: false,
    alarms: []
  }
}

function normalizeAlarm(raw, fallbackIdx) {
  var a = raw && typeof raw === "object" ? raw : ({})
  var id = sanitizePlainText(a.id, 32).replace(/[^A-Za-z0-9_-]/g, "")
  if (!id) id = "alarm_" + String(fallbackIdx || 0)
  return {
    id: id,
    hour: clampInt(a.hour, 0, 23, 8),
    minute: clampInt(a.minute, 0, 59, 0),
    label: sanitizePlainText(a.label, 80) || "Alarm",
    repeat: a.repeat === "daily" ? "daily" : "once",
    enabled: !!a.enabled,
    action: ["none", "start_clicker", "stop_clicker"].indexOf(a.action) >= 0 ? a.action : "none",
    lastFiredKey: sanitizePlainText(a.lastFiredKey, 24)
  }
}

function cloneAlarms(arr) {
  if (!Array.isArray(arr)) return []
  var out = []
  var limit = Math.min(20, arr.length)
  for (var i = 0; i < limit; i++) {
    out.push(normalizeAlarm(arr[i], i))
  }
  out.sort(function(x, y) {
    return (x.hour * 60 + x.minute) - (y.hour * 60 + y.minute)
  })
  return out
}

function formatAlarmTime(hour, minute) {
  return pad2(clampInt(hour, 0, 23, 0)) + ":" + pad2(clampInt(minute, 0, 59, 0))
}

function localMinuteKey(nowDate) {
  var d = nowDate || new Date()
  return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
    + " " + pad2(d.getHours()) + ":" + pad2(d.getMinutes())
}

function nextAlarmInfo(alarms, nowDate) {
  var list = Array.isArray(alarms) ? alarms : []
  var d = nowDate || new Date()
  var nowMs = d.getTime()
  var best = null
  var bestDiff = -1
  var armedCount = 0

  for (var i = 0; i < list.length; i++) {
    var a = list[i]
    if (!a || !a.enabled) continue
    armedCount += 1
    var target = new Date(d.getFullYear(), d.getMonth(), d.getDate(), a.hour, a.minute, 0, 0)
    if (target.getTime() <= nowMs) {
      target = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1, a.hour, a.minute, 0, 0)
    }
    var diff = target.getTime() - nowMs
    if (bestDiff < 0 || diff < bestDiff) {
      bestDiff = diff
      best = a
    }
  }
  return {
    armedCount: armedCount,
    alarm: best,
    remainingMs: bestDiff >= 0 ? bestDiff : 0,
    progress: bestDiff >= 0 ? Math.min(1, Math.max(0, 1 - bestDiff / 86400000)) : 0
  }
}

function parseState(raw) {
  var d = defaultState()
  if (!raw || typeof raw !== "string") return d
  var obj
  try {
    obj = JSON.parse(raw)
  } catch (e) {
    return d
  }
  if (!obj || typeof obj !== "object") return d

  d.hotkeyCombo = obj.hotkeyCombo !== undefined ? normalizeHotkey(obj.hotkeyCombo) : "SUPER + F1"
  d.rateMode = obj.rateMode === "cps" ? "cps" : "interval"
  d.cps = clampInt(obj.cps, 1, 100, 10)
  d.intervalValue = clampInt(obj.intervalValue, 1, 999999, 1)
  d.intervalUnit = ["ms", "s", "m", "h"].indexOf(obj.intervalUnit) >= 0 ? obj.intervalUnit : "s"
  d.mouseButton = ["left", "right", "middle"].indexOf(obj.mouseButton) >= 0 ? obj.mouseButton : "left"
  d.doubleClick = !!obj.doubleClick
  d.stopMode = ["infinite", "count", "countdown"].indexOf(obj.stopMode) >= 0 ? obj.stopMode : "infinite"
  d.maxClicks = clampInt(obj.maxClicks, 1, 1000000, 500)
  d.delaySeconds = clampInt(obj.delaySeconds, 0, 3600, 3)
  d.positionMode = obj.positionMode === "fixed" ? "fixed" : "cursor"
  d.fixedX = clampInt(obj.fixedX, 0, 32768, 0)
  d.fixedY = clampInt(obj.fixedY, 0, 32768, 0)

  d.countdownHours = clampInt(obj.countdownHours, 0, 23, 0)
  d.countdownMinutes = clampInt(obj.countdownMinutes, 0, 59, 5)
  d.countdownSeconds = clampInt(obj.countdownSeconds, 0, 59, 0)
  d.countdownLink = ["none", "start_clicker", "stop_clicker"].indexOf(obj.countdownLink) >= 0 ? obj.countdownLink : "none"

  d.reminderValue = clampInt(obj.reminderValue, 1, 999, 15)
  d.reminderUnit = ["s", "m", "h"].indexOf(obj.reminderUnit) >= 0 ? obj.reminderUnit : "m"
  d.reminderMessage = sanitizePlainText(obj.reminderMessage, 120) || "Time check!"
  d.reminderClickAlso = !!obj.reminderClickAlso
  d.alarms = cloneAlarms(obj.alarms)
  return d
}
