#!/usr/bin/env node
import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(here, "..");

const modelSrc = fs
  .readFileSync(path.join(rootDir, "AutoclickerModel.js"), "utf8")
  .replace(/^\s*\.pragma\s+library\s*/m, "");

const M = new Function(
  modelSrc +
    "\nreturn { isSessionKnownUnlocked, planInputRequest, defaultState, parseState, rateToIntervalMs, normalizeHotkey, hotkeyMeta };"
)();

// 1. Fail-closed lock predicate
assert.equal(M.isSessionKnownUnlocked(null), false);
assert.equal(M.isSessionKnownUnlocked(undefined), false);
assert.equal(M.isSessionKnownUnlocked({}), false);
assert.equal(M.isSessionKnownUnlocked({ sessionLocked: undefined }), false);
assert.equal(M.isSessionKnownUnlocked({ sessionLocked: true }), false);
assert.equal(M.isSessionKnownUnlocked({ sessionLocked: false }), true);

// 2. Shared input path planner rejects unless explicitly unlocked
assert.deepEqual(M.planInputRequest(null, true, true), {
  allowed: false,
  action: "reject_and_clear",
});
assert.deepEqual(M.planInputRequest({ sessionLocked: true }, true, true), {
  allowed: false,
  action: "reject_and_clear",
});
assert.deepEqual(M.planInputRequest({ sessionLocked: true }, false, false), {
  allowed: false,
  action: "reject_and_clear",
});
assert.deepEqual(M.planInputRequest({ sessionLocked: false }, false, true), {
  allowed: true,
  action: "queue_until_ready",
});
assert.deepEqual(M.planInputRequest({ sessionLocked: false }, true, true), {
  allowed: true,
  action: "dispatch_now",
});

// 3. Stateful simulation: pending work cleared on lock + zero replay after unlock
function createHarness() {
  const writes = [];
  const state = {
    shell: { sessionLocked: false },
    helperAvailable: true,
    helperRunning: false,
    helperReady: false,
    pendingHelperCmd: "",
    delayedCmd: "",
    clickerPhase: "idle",
  };

  function clearQueuedInput() {
    state.pendingHelperCmd = "";
    state.delayedCmd = "";
  }

  function stopClicker() {
    clearQueuedInput();
    if (state.helperRunning && state.helperReady) {
      writes.push("STOP");
    }
    state.clickerPhase = "idle";
  }

  function sendHelper(cmd) {
    const decision = M.planInputRequest(state.shell, state.helperReady, state.helperRunning);
    if (!decision.allowed) {
      clearQueuedInput();
      return false;
    }
    if (decision.action === "dispatch_now") {
      writes.push(cmd);
      return true;
    }
    state.pendingHelperCmd = cmd;
    state.helperRunning = true;
    return true;
  }

  function startClicker(fixedPos = false) {
    if (!M.isSessionKnownUnlocked(state.shell)) {
      clearQueuedInput();
      return false;
    }
    state.clickerPhase = "clicking";
    if (fixedPos) {
      state.delayedCmd = "START 1000 left 0 0 0";
      return true;
    }
    return sendHelper("START 1000 left 0 0 0");
  }

  function triggerSingleClick() {
    if (!M.isSessionKnownUnlocked(state.shell)) {
      clearQueuedInput();
      return false;
    }
    return sendHelper("CLICK left 0");
  }

  function onHelperReady() {
    state.helperReady = true;
    if (!M.isSessionKnownUnlocked(state.shell)) {
      clearQueuedInput();
      stopClicker();
      return;
    }
    if (state.pendingHelperCmd) {
      const cmd = state.pendingHelperCmd;
      state.pendingHelperCmd = "";
      writes.push(cmd);
    }
  }

  function onDelayedFixedStart() {
    const cmd = state.delayedCmd;
    state.delayedCmd = "";
    if (!M.isSessionKnownUnlocked(state.shell) || state.clickerPhase === "idle" || !cmd) {
      clearQueuedInput();
      if (!M.isSessionKnownUnlocked(state.shell)) stopClicker();
      return false;
    }
    return sendHelper(cmd);
  }

  function setLocked(locked) {
    state.shell = locked === null ? null : { sessionLocked: locked };
    if (!M.isSessionKnownUnlocked(state.shell)) {
      clearQueuedInput();
      stopClicker();
    }
  }

  return {
    writes,
    state,
    sendHelper,
    startClicker,
    triggerSingleClick,
    onHelperReady,
    onDelayedFixedStart,
    setLocked,
  };
}

// Case A: Pending helper command queued while unlocked, then locked before READY -> cleared, no replay after unlock
{
  const h = createHarness();
  assert.equal(h.startClicker(false), true);
  assert.equal(h.state.pendingHelperCmd, "START 1000 left 0 0 0");
  h.setLocked(true);
  assert.equal(h.state.pendingHelperCmd, "");
  assert.equal(h.state.clickerPhase, "idle");
  h.onHelperReady();
  assert.deepEqual(h.writes, ["STOP"]);
  h.setLocked(false);
  assert.equal(h.state.pendingHelperCmd, "");
  assert.equal(h.state.clickerPhase, "idle");
  assert.deepEqual(h.writes, ["STOP"]);
}

// Case B: Pending fixed-position delayed start cleared on lock + no replay on unlock
{
  const h = createHarness();
  assert.equal(h.startClicker(true), true);
  assert.equal(h.state.delayedCmd, "START 1000 left 0 0 0");
  h.setLocked(true);
  assert.equal(h.state.delayedCmd, "");
  assert.equal(h.onDelayedFixedStart(), false);
  h.setLocked(false);
  assert.deepEqual(h.writes, []);
}

// Case C: New requests while locked (start, click, countdown/alarm/reminder click) are rejected with no replay on unlock
{
  const h = createHarness();
  h.state.helperRunning = true;
  h.state.helperReady = true;
  h.setLocked(true);
  assert.equal(h.startClicker(false), false);
  assert.equal(h.triggerSingleClick(), false);
  assert.equal(h.sendHelper("CLICK right 1"), false);
  assert.equal(h.state.pendingHelperCmd, "");
  assert.equal(h.state.clickerPhase, "idle");
  h.setLocked(false);
  assert.deepEqual(h.writes, ["STOP"]);
}

// Case D: Unknown shell lock state (null) rejects input
{
  const h = createHarness();
  h.setLocked(null);
  assert.equal(h.startClicker(false), false);
  assert.equal(h.triggerSingleClick(), false);
  assert.equal(h.sendHelper("START 1000 left 0 0 0"), false);
}

// 4. Static contract verification on Service.qml
const serviceQml = fs.readFileSync(path.join(rootDir, "Service.qml"), "utf8");
assert.match(serviceQml, /M\.isSessionKnownUnlocked\(root\.shell\)/);
assert.match(serviceQml, /M\.planInputRequest\(root\.shell,\s*helperReady,\s*helperProc\.running\)/);
assert.match(serviceQml, /onShellChanged:\s*enforceLockGuard\(\)/);
assert.match(serviceQml, /onSessionLockedChanged[\s\S]*root\.enforceLockGuard\(\)/);
assert.ok(!serviceQml.includes("config.stopOnLock"), "Lock guard must not be bypassable by config");

console.log("LOCK_GUARD_TESTS_PASSED");
