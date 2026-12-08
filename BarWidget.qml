import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "AutoclickerModel.js" as M

// Bar face and Focus Ring + Side Rail panel for sphyr.autoclicker.
BarWidget {
  id: root
  moduleName: "sphyr.autoclicker"

  property int _serviceRetry: 0
  readonly property var svc: {
    var _r = _serviceRetry
    return bar && bar.shell && typeof bar.shell.serviceFor === "function"
      ? bar.shell.serviceFor("sphyr.autoclicker") : null
  }
  Timer {
    interval: 250
    repeat: true
    running: !root.ready && root._serviceRetry < 40
    onTriggered: root._serviceRetry += 1
  }

  readonly property bool ready: svc !== null && svc !== undefined
  readonly property bool helperAvailable: ready ? svc.helperAvailable : false
  readonly property string helperError: ready ? svc.helperError : ""
  readonly property string hotkeyCombo: ready ? svc.hotkeyCombo : "SUPER + F1"
  readonly property string hotkeyStatus: ready ? svc.hotkeyStatus : "idle"
  readonly property string hotkeyDetail: ready ? svc.hotkeyDetail : ""

  readonly property string clickerPhase: ready ? svc.clickerPhase : "idle"
  readonly property bool clickerActive: ready ? svc.clickerActive : false
  readonly property int clickCount: ready ? svc.clickCount : 0
  readonly property string rateMode: ready ? svc.rateMode : "interval"
  readonly property int cps: ready ? svc.cps : 10
  readonly property int intervalValue: ready ? svc.intervalValue : 1
  readonly property string intervalUnit: ready ? svc.intervalUnit : "s"
  readonly property string mouseButton: ready ? svc.mouseButton : "left"
  readonly property bool doubleClick: ready ? svc.doubleClick : false
  readonly property string stopMode: ready ? svc.stopMode : "infinite"
  readonly property int maxClicks: ready ? svc.maxClicks : 500
  readonly property int delaySeconds: ready ? svc.delaySeconds : 3
  readonly property real delayRemainingMs: ready ? svc.delayRemainingMs : 0
  readonly property string positionMode: ready ? svc.positionMode : "cursor"
  readonly property int fixedX: ready ? svc.fixedX : 0
  readonly property int fixedY: ready ? svc.fixedY : 0
  readonly property int pickCountdown: ready ? svc.pickCountdown : 0
  readonly property string rateSummary: ready ? svc.rateSummary : "1s"

  readonly property bool countdownRunning: ready ? svc.countdownRunning : false
  readonly property bool countdownPaused: ready ? svc.countdownPaused : false
  readonly property bool countdownActive: ready ? svc.countdownActive : false
  readonly property string countdownClock: ready ? svc.countdownClock : "05:00"
  readonly property real countdownProgress: ready ? svc.countdownProgress : 0
  readonly property string countdownLink: ready ? svc.countdownLink : "none"
  readonly property int countdownHours: ready ? svc.countdownHours : 0
  readonly property int countdownMinutes: ready ? svc.countdownMinutes : 5
  readonly property int countdownSeconds: ready ? svc.countdownSeconds : 0

  readonly property bool reminderRunning: ready ? svc.reminderRunning : false
  readonly property bool reminderPaused: ready ? svc.reminderPaused : false
  readonly property bool reminderActive: ready ? svc.reminderActive : false
  readonly property string reminderClock: ready ? svc.reminderClock : "15:00"
  readonly property real reminderProgress: ready ? svc.reminderProgress : 0
  readonly property int reminderValue: ready ? svc.reminderValue : 15
  readonly property string reminderUnit: ready ? svc.reminderUnit : "m"
  readonly property string reminderMessage: ready ? svc.reminderMessage : "Time check!"
  readonly property bool reminderClickAlso: ready ? svc.reminderClickAlso : false
  readonly property int reminderFiredCount: ready ? svc.reminderFiredCount : 0

  readonly property bool stopwatchRunning: ready ? svc.stopwatchRunning : false
  readonly property bool stopwatchActive: ready ? svc.stopwatchActive : false
  readonly property string stopwatchClock: ready ? svc.stopwatchClock : "00:00:00.0"
  readonly property real stopwatchProgress: ready ? svc.stopwatchProgress : 0
  readonly property var stopwatchLaps: ready ? svc.stopwatchLaps : []

  readonly property var alarms: ready ? svc.alarms : []
  readonly property bool anyAlarmArmed: ready ? svc.anyAlarmArmed : false
  readonly property var nextAlarm: ready ? svc.nextAlarm : ({ armedCount: 0, alarm: null, remainingMs: 0, progress: 0 })

  readonly property bool chimeActive: ready ? svc.chimeActive : false

  readonly property color accent: Commons.Color.accent
  readonly property color fg: bar ? bar.foreground : Commons.Color.foreground
  readonly property color popBg: Commons.Color.popups.background
  readonly property color popFg: Commons.Color.popups.text
  readonly property string fontFamily: bar && bar.fontFamily ? bar.fontFamily : Style.font.family

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  property bool popupOpen: false
  property string activeMode: "clicker" // clicker | countdown | remind | alarm | timer

  // Draft values for adding a new alarm
  property int draftAlarmHour: (new Date().getHours() + 1) % 24
  property int draftAlarmMinute: 0
  property string draftAlarmRepeat: "once"
  property string draftAlarmAction: "none"

  readonly property bool alarmSoon: anyAlarmArmed && nextAlarm.remainingMs > 0 && nextAlarm.remainingMs <= 3600000
  readonly property bool anyRunning: clickerActive || countdownRunning || reminderRunning || stopwatchRunning || alarmSoon

  readonly property string barIcon: {
    if (clickerActive) return "󰳽"
    if (countdownRunning) return "󰔟"
    if (reminderRunning) return "󰂞"
    if (stopwatchRunning) return "󰔛"
    if (alarmSoon) return "󰀠"
    return "󰳽"
  }

  readonly property string barText: {
    if (clickerPhase === "delay") {
      var sec = Math.max(1, Math.ceil(delayRemainingMs / 1000))
      return "󰔟  " + sec + "s"
    }
    if (clickerPhase === "clicking") {
      var cStr = Commons.I18n.formatNumber(clickCount)
      if (countdownRunning) return "󰳽  " + cStr + " · " + countdownClock
      return "󰳽  " + cStr
    }
    if (countdownRunning) return "󰔟  " + countdownClock
    if (reminderRunning) return "󰂞  " + reminderClock
    if (stopwatchRunning) return "󰔛  " + M.formatClock(svc ? svc.stopwatchElapsedMs : 0, true)
    if (alarmSoon && nextAlarm.alarm) {
      return "󰀠  " + M.formatAlarmTime(nextAlarm.alarm.hour, nextAlarm.alarm.minute)
    }
    return "󰳽"
  }

  readonly property real barProgress: {
    if (clickerActive) return svc ? svc.clickerProgress : 0
    if (countdownRunning) return countdownProgress
    if (reminderRunning) return reminderProgress
    if (stopwatchRunning) return stopwatchProgress
    if (alarmSoon) return nextAlarm.progress
    return 0
  }

  readonly property string barTooltip: {
    if (!ready) return M.sanitizePlainText(strings.t("app.name"), 80)
    if (clickerPhase === "delay") {
      var s = Math.max(1, Math.ceil(delayRemainingMs / 1000))
      return M.sanitizePlainText(strings.t("tooltip.delay").arg(s), 120)
    }
    if (clickerPhase === "clicking") {
      return M.sanitizePlainText(
        strings.t("tooltip.clicking").arg(Commons.I18n.formatNumber(clickCount)).arg(rateSummary),
        120
      )
    }
    if (countdownRunning) return M.sanitizePlainText(strings.t("tooltip.countdown").arg(countdownClock), 120)
    if (reminderRunning) return M.sanitizePlainText(strings.t("tooltip.remind").arg(reminderClock), 120)
    if (stopwatchRunning) return M.sanitizePlainText(strings.t("tooltip.timer").arg(stopwatchClock), 120)
    if (anyAlarmArmed && nextAlarm.alarm) {
      return M.sanitizePlainText(
        strings.t("tooltip.alarm")
          .arg(M.formatAlarmTime(nextAlarm.alarm.hour, nextAlarm.alarm.minute))
          .arg(M.formatShortDuration(nextAlarm.remainingMs)),
        120
      )
    }
    return M.sanitizePlainText(strings.t("tooltip.idle"), 120)
  }

  // Focus Ring calculations per selected mode
  readonly property real activeRingProgress: {
    switch (activeMode) {
    case "clicker": return svc ? svc.clickerProgress : 0
    case "countdown": return countdownProgress
    case "remind": return reminderProgress
    case "alarm": return nextAlarm.progress
    case "timer": return stopwatchProgress
    default: return 0
    }
  }

  readonly property string activeRingText: {
    switch (activeMode) {
    case "clicker":
      if (clickerPhase === "delay") return Math.max(1, Math.ceil(delayRemainingMs / 1000)) + "s"
      return Commons.I18n.formatNumber(clickCount)
    case "countdown":
      return countdownClock
    case "remind":
      return reminderClock
    case "alarm":
      return nextAlarm.alarm ? M.formatAlarmTime(nextAlarm.alarm.hour, nextAlarm.alarm.minute) : "--:--"
    case "timer":
      return M.formatClock(svc ? svc.stopwatchElapsedMs : 0, true)
    default:
      return "0"
    }
  }

  readonly property string activeRingSub: {
    switch (activeMode) {
    case "clicker":
      if (clickerPhase === "delay") return strings.t("status.delay").arg(Math.max(1, Math.ceil(delayRemainingMs / 1000)))
      if (stopMode === "count") return strings.t("clicks.ofTarget").arg(Commons.I18n.formatNumber(maxClicks))
      if (stopMode === "countdown") return countdownActive ? countdownClock : strings.t("clicker.stop.countdown")
      return rateSummary
    case "countdown":
      if (countdownRunning) return strings.t("status.running")
      if (countdownPaused) return strings.t("status.paused")
      return strings.t("status.idle")
    case "remind":
      return strings.tn("remind.firedCount", reminderFiredCount).arg(Commons.I18n.formatNumber(reminderFiredCount))
    case "alarm":
      return nextAlarm.armedCount > 0
        ? strings.tn("alarm.armed", nextAlarm.armedCount).arg(Commons.I18n.formatNumber(nextAlarm.armedCount))
        : strings.t("alarm.noneArmed")
    case "timer":
      return strings.tn("timer.laps", stopwatchLaps.length).arg(Commons.I18n.formatNumber(stopwatchLaps.length))
    default:
      return ""
    }
  }

  readonly property string backgroundSummary: {
    var parts = []
    if (activeMode !== "clicker" && clickerActive) {
      parts.push("󰳽 " + Commons.I18n.formatNumber(clickCount))
    }
    if (activeMode !== "countdown" && countdownRunning) {
      parts.push("󰔟 " + countdownClock)
    }
    if (activeMode !== "remind" && reminderRunning) {
      parts.push("󰂞 " + reminderClock)
    }
    if (activeMode !== "alarm" && anyAlarmArmed && nextAlarm.alarm) {
      parts.push("󰀠 " + M.formatAlarmTime(nextAlarm.alarm.hour, nextAlarm.alarm.minute))
    }
    if (activeMode !== "timer" && stopwatchRunning) {
      parts.push("󰔛 " + M.formatClock(svc ? svc.stopwatchElapsedMs : 0, true))
    }
    return parts.length > 0 ? parts.join("  ·  ") : strings.t("common.bgNone")
  }

  // Shell panel contract
  readonly property bool opened: popupOpen
  function open() { popupOpen = true }
  function close() { popupOpen = false }
  function togglePanel() { popupOpen = !popupOpen }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  IpcHandler {
    target: "sphyr.autoclicker"
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.togglePanel() }
    function openMode(mode: string): void {
      if (["clicker", "countdown", "remind", "alarm", "timer"].indexOf(mode) >= 0) root.activeMode = mode
      root.open()
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.vertical ? root.barIcon : root.barText
    foreground: root.anyRunning ? root.accent : (root.bar ? root.bar.barForeground : Commons.Color.foreground)
    dimmed: (root.countdownPaused || root.reminderPaused) && !root.anyRunning
    useActiveColor: false
    tooltipText: root.barTooltip
    horizontalMargin: 8.75
    verticalPadding: 8.75

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        if (root.ready) root.svc.toggleClicker()
      } else if (mouseButton === Qt.MiddleButton) {
        if (root.ready) root.svc.stopAll()
      } else {
        root.togglePanel()
      }
    }
  }

  Rectangle {
    visible: root.anyRunning && !root.vertical
    anchors.left: parent.left
    anchors.leftMargin: Style.space(6)
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Style.space(3)
    height: Math.max(1, Style.space(2))
    width: Math.max(0, (parent.width - Style.space(12)) * root.barProgress)
    radius: height / 2
    color: root.accent
    opacity: 0.85
    Behavior on width { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }
  }

  KeyboardPanel {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    focusTarget: panelBody
    contentWidth: popup.fittedContentWidth(Style.space(508))
    contentHeight: popup.fittedContentHeight(panelBody.implicitHeight)

    Item {
      id: panelBody
      width: parent.width
      implicitHeight: Math.max(railBox.implicitHeight, stageCol.implicitHeight)
      Keys.onEscapePressed: root.close()

      // ---- Left Side Rail
      Rectangle {
        id: railBox
        anchors.left: parent.left
        anchors.top: parent.top
        width: Style.space(74)
        height: parent.implicitHeight
        // Reserve explicit vertical gap between the bottom rail button and IPC label
        implicitHeight: railCol.implicitHeight + ipcLabel.implicitHeight + Style.space(32)
        radius: Style.cornerRadius
        color: Util.alpha(root.popFg, 0.04)
        border.width: 1
        border.color: Util.alpha(root.popFg, 0.10)

        Column {
          id: railCol
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: Style.space(6)
          spacing: Style.space(6)

          Repeater {
            model: [
              { id: "clicker",   icon: "󰳽", label: strings.t("rail.clicker"),   live: root.clickerActive },
              { id: "countdown", icon: "󰔟", label: strings.t("rail.countdown"), live: root.countdownRunning },
              { id: "remind",    icon: "󰂞", label: strings.t("rail.remind"),    live: root.reminderRunning },
              { id: "alarm",     icon: "󰀠", label: strings.t("rail.alarm"),     live: root.anyAlarmArmed },
              { id: "timer",     icon: "󰔛", label: strings.t("rail.timer"),     live: root.stopwatchRunning }
            ]

            delegate: Rectangle {
              required property var modelData
              readonly property bool selected: root.activeMode === modelData.id
              width: railCol.width
              height: Style.space(48)
              radius: Style.cornerRadius
              color: selected ? Util.alpha(root.accent, 0.22) : (railHover.hovered ? Util.alpha(root.popFg, 0.06) : "transparent")
              border.width: 1
              border.color: selected ? Util.alpha(root.accent, 0.72) : "transparent"

              Rectangle {
                visible: modelData.live
                width: Style.space(6)
                height: Style.space(6)
                radius: width / 2
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Style.space(5)
                color: root.accent
              }

              Column {
                anchors.centerIn: parent
                spacing: Style.space(2)
                Text {
                  textFormat: Text.PlainText
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: modelData.icon
                  color: selected ? root.accent : root.popFg
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.title
                }
                Text {
                  textFormat: Text.PlainText
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: modelData.label
                  color: selected ? root.popFg : Util.alpha(root.popFg, 0.72)
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
              }

              HoverHandler { id: railHover }
              TapHandler {
                onTapped: root.activeMode = modelData.id
              }
            }
          }
        }

        Text {
          id: ipcLabel
          textFormat: Text.PlainText
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.margins: Style.space(8)
          horizontalAlignment: Text.AlignHCenter
          text: M.hotkeyMeta(root.hotkeyCombo).shortLabel
          color: root.hotkeyStatus === "active" ? root.accent : Util.alpha(root.popFg, 0.42)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }

      // ---- Main Stage
      Column {
        id: stageCol
        anchors.left: railBox.right
        anchors.leftMargin: Style.space(12)
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(10)

        // 1. Header
        Item {
          width: parent.width
          height: Math.max(stageTitle.implicitHeight, statusPill.implicitHeight)

          Text {
            id: stageTitle
            textFormat: Text.PlainText
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: {
              switch (root.activeMode) {
              case "countdown": return strings.t("countdown.title")
              case "remind": return strings.t("remind.title")
              case "alarm": return strings.t("alarm.title")
              case "timer": return strings.t("timer.title")
              default: return strings.t("clicker.title")
              }
            }
            color: root.popFg
            font.family: root.fontFamily
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }

          Row {
            id: statusPill
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(6)

            Button {
              visible: root.chimeActive
              iconText: "󰝟"
              text: strings.t("common.silence")
              foreground: root.popFg
              accent: root.accent
              bordered: true
              fontSize: Style.font.caption
              iconSize: Style.font.caption
              horizontalPadding: Style.space(6)
              verticalPadding: Style.space(2)
              onClicked: if (root.ready) root.svc.stopChime()
            }

            Rectangle {
              implicitWidth: badgeText.implicitWidth + Style.space(14)
              implicitHeight: badgeText.implicitHeight + Style.space(6)
              radius: height / 2
              color: root.helperAvailable ? Util.alpha(root.accent, 0.18) : Util.alpha(Commons.Color.urgent, 0.22)
              border.width: 1
              border.color: root.helperAvailable ? Util.alpha(root.accent, 0.65) : Commons.Color.urgent

              Text {
                id: badgeText
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: root.helperAvailable
                  ? (root.activeMode === "clicker" ? (strings.t("status.ready") + " · " + root.rateSummary) : strings.t("status.ready"))
                  : (root.helperError || strings.t("status.unavailable"))
                color: root.helperAvailable ? root.accent : Commons.Color.urgent
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
            }
          }
        }

        // 2. Focus Ring Hero Card
        Rectangle {
          width: parent.width
          implicitHeight: ringRow.implicitHeight + Style.space(20)
          radius: Style.cornerRadius
          color: Util.alpha(root.popFg, 0.04)
          border.width: 1
          border.color: Util.alpha(root.popFg, 0.10)

          Row {
            id: ringRow
            anchors.fill: parent
            anchors.margins: Style.space(10)
            spacing: Style.space(14)

            Item {
              id: ringItem
              width: Style.space(114)
              height: Style.space(114)

              Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                  strokeColor: Util.alpha(root.popFg, 0.12)
                  strokeWidth: Style.space(7)
                  fillColor: "transparent"
                  capStyle: ShapePath.RoundCap
                  PathAngleArc {
                    centerX: ringItem.width / 2
                    centerY: ringItem.height / 2
                    radiusX: ringItem.width / 2 - Style.space(7)
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle: 360
                  }
                }

                ShapePath {
                  strokeColor: root.accent
                  strokeWidth: Style.space(7)
                  fillColor: "transparent"
                  capStyle: ShapePath.RoundCap
                  PathAngleArc {
                    centerX: ringItem.width / 2
                    centerY: ringItem.height / 2
                    radiusX: ringItem.width / 2 - Style.space(7)
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle: Math.max(0.01, 360 * root.activeRingProgress)
                    Behavior on sweepAngle {
                      NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic }
                    }
                  }
                }
              }

              Column {
                anchors.centerIn: parent
                width: ringItem.width - Style.space(20)
                spacing: Style.space(1)

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  elide: Text.ElideRight
                  text: root.activeRingText
                  color: root.popFg
                  font.family: root.fontFamily
                  font.pixelSize: root.activeRingText.length > 6 ? Style.font.subtitle : Style.font.title
                  font.bold: true
                }
                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  elide: Text.ElideRight
                  text: root.activeRingSub
                  color: root.accent
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
              }
            }

            Column {
              width: ringRow.width - ringItem.width - ringRow.spacing
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(8)

              Text {
                textFormat: Text.PlainText
                width: parent.width
                wrapMode: Text.WordWrap
                text: {
                  if (root.activeMode === "clicker") {
                    var btnLabel = strings.t("clicker.btn." + root.mouseButton)
                    var typeLabel = root.doubleClick ? strings.t("clicker.type.double") : strings.t("clicker.type.single")
                    var posLabel = root.positionMode === "fixed"
                      ? (strings.t("clicker.pos.fixed") + ": " + root.fixedX + ", " + root.fixedY)
                      : strings.t("clicker.pos.cursor")
                    return btnLabel + " · " + typeLabel + "\n" + posLabel
                  }
                  if (root.activeMode === "countdown") {
                    return strings.t("countdown.action") + ": " + strings.t("countdown.action." + root.countdownLink)
                  }
                  if (root.activeMode === "remind") {
                    return strings.t("remind.every") + ": " + root.reminderValue + " " + strings.t("remind.unit." + root.reminderUnit)
                  }
                  if (root.activeMode === "alarm") {
                    if (root.nextAlarm.alarm) {
                      return strings.t("alarm.nextIn").arg(M.formatShortDuration(root.nextAlarm.remainingMs))
                        + "\n" + root.nextAlarm.alarm.label
                    }
                    return strings.t("alarm.noneArmed")
                  }
                  return root.stopwatchRunning ? strings.t("status.running") : strings.t("status.idle")
                }
                color: Util.alpha(root.popFg, 0.82)
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
              }

              // Primary Hero Action Row (Mode-specific)
              Row {
                spacing: Style.space(6)

                Button {
                  visible: root.activeMode === "clicker"
                  iconText: root.clickerActive ? "󰓛" : "󰐊"
                  text: root.clickerActive ? strings.t("clicker.stop") : strings.t("clicker.start")
                  foreground: root.popFg
                  accent: root.accent
                  bordered: true
                  selected: root.clickerActive
                  onClicked: {
                    if (!root.ready) return
                    if (root.clickerActive) root.svc.stopClicker()
                    else root.svc.startClickerFromUi()
                  }
                }
                Button {
                  visible: root.activeMode === "clicker" && !root.clickerActive && root.clickCount > 0
                  iconText: "󰜉"
                  tooltipText: strings.t("clicker.reset")
                  foreground: root.popFg
                  accent: root.accent
                  bordered: true
                  onClicked: if (root.ready) root.svc.resetClickCounter()
                }

                Button {
                  visible: root.activeMode === "countdown"
                  iconText: root.countdownRunning ? "󰏤" : "󰐊"
                  text: root.countdownRunning
                    ? strings.t("countdown.pause")
                    : (root.countdownPaused ? strings.t("countdown.resume") : strings.t("countdown.start"))
                  foreground: root.popFg
                  accent: root.accent
                  bordered: true
                  selected: root.countdownRunning
                  onClicked: if (root.ready) root.svc.toggleCountdown()
                }
                Button {
                  visible: root.activeMode === "countdown"
                  iconText: "󰜉"
                  tooltipText: strings.t("countdown.reset")
                  foreground: root.popFg
                  accent: root.accent
                  bordered: true
                  onClicked: if (root.ready) root.svc.resetCountdown()
                }

                Button {
                  visible: root.activeMode === "remind"
                  iconText: root.reminderRunning ? "󰏤" : "󰐊"
                  text: root.reminderRunning ? strings.t("remind.pause") : strings.t("remind.start")
                  foreground: root.popFg
                  accent: root.accent
                  bordered: true
                  selected: root.reminderRunning
                  onClicked: if (root.ready) root.svc.toggleReminder()
                }
                Button {
                  visible: root.activeMode === "remind" && root.reminderActive
                  iconText: "󰓛"
                  text: strings.t("remind.stop")
                  foreground: root.popFg
                  accent: root.accent
                  bordered: true
                  onClicked: if (root.ready) root.svc.stopReminder()
                }

                Button {
                  visible: root.activeMode === "timer"
                  iconText: root.stopwatchRunning ? "󰏤" : "󰐊"
                  text: root.stopwatchRunning
                    ? strings.t("timer.pause")
                    : (root.stopwatchActive ? strings.t("timer.resume") : strings.t("timer.start"))
                  foreground: root.popFg
                  accent: root.accent
                  bordered: true
                  selected: root.stopwatchRunning
                  onClicked: if (root.ready) root.svc.toggleStopwatch()
                }
                Button {
                  visible: root.activeMode === "timer" && root.stopwatchActive
                  text: strings.t("timer.lap")
                  foreground: root.popFg
                  accent: root.accent
                  bordered: true
                  onClicked: if (root.ready) root.svc.lapStopwatch()
                }
                Button {
                  visible: root.activeMode === "timer" && root.stopwatchActive
                  iconText: "󰜉"
                  tooltipText: strings.t("timer.reset")
                  foreground: root.popFg
                  accent: root.accent
                  bordered: true
                  onClicked: if (root.ready) root.svc.resetStopwatch()
                }
              }
            }
          }
        }

        // 3A. CLICKER CONTROLS
        Column {
          visible: root.activeMode === "clicker"
          width: parent.width
          spacing: Style.space(8)

          // Rate / Interval box
          Rectangle {
            width: parent.width
            implicitHeight: rateCol.implicitHeight + Style.space(16)
            radius: Style.cornerRadius
            color: Util.alpha(root.popFg, 0.04)
            border.width: 1
            border.color: Util.alpha(root.popFg, 0.10)

            Column {
              id: rateCol
              anchors.fill: parent
              anchors.margins: Style.space(8)
              spacing: Style.space(6)

              Item {
                width: parent.width
                height: Math.max(rateLbl.implicitHeight, rateModeSeg.implicitHeight)

                Text {
                  id: rateLbl
                  textFormat: Text.PlainText
                  anchors.left: parent.left
                  anchors.verticalCenter: parent.verticalCenter
                  text: strings.t("clicker.rateTitle").toUpperCase()
                  color: Util.alpha(root.popFg, 0.7)
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }

                ButtonGroup {
                  id: rateModeSeg
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  foreground: root.popFg
                  background: root.popBg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  focusable: false
                  value: root.rateMode
                  options: [
                    { value: "cps", label: strings.t("clicker.mode.cps") },
                    { value: "interval", label: strings.t("clicker.mode.interval") }
                  ]
                  onChanged: function(v) { if (root.ready) root.svc.setRateMode(v) }
                }
              }

              Row {
                width: parent.width
                spacing: Style.space(6)

                NumberField {
                  visible: root.rateMode === "cps"
                  fieldWidth: Style.space(92)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 1
                  to: 100
                  stepSize: 1
                  value: root.cps
                  onModified: function(v) { if (root.ready) root.svc.setCps(v) }
                }

                ButtonGroup {
                  visible: root.rateMode === "cps"
                  foreground: root.popFg
                  background: root.popBg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  focusable: false
                  value: String(root.cps)
                  options: ["5", "10", "25", "50"]
                  onChanged: function(v) { if (root.ready) root.svc.setCps(Number(v)) }
                }

                NumberField {
                  visible: root.rateMode === "interval"
                  fieldWidth: Style.space(92)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 1
                  to: 999999
                  stepSize: 1
                  value: root.intervalValue
                  onModified: function(v) { if (root.ready) root.svc.setIntervalValue(v) }
                }

                ButtonGroup {
                  visible: root.rateMode === "interval"
                  foreground: root.popFg
                  background: root.popBg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  focusable: false
                  value: root.intervalUnit
                  options: [
                    { value: "ms", label: strings.t("clicker.unit.ms") },
                    { value: "s", label: strings.t("clicker.unit.s") },
                    { value: "m", label: strings.t("clicker.unit.m") },
                    { value: "h", label: strings.t("clicker.unit.h") }
                  ]
                  onChanged: function(v) { if (root.ready) root.svc.setIntervalUnit(v) }
                }
              }

              Row {
                width: parent.width
                spacing: Style.space(6)

                ButtonGroup {
                  foreground: root.popFg
                  background: root.popBg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  focusable: false
                  value: root.mouseButton
                  options: [
                    { value: "left", label: strings.t("clicker.btn.left") },
                    { value: "right", label: strings.t("clicker.btn.right") },
                    { value: "middle", label: strings.t("clicker.btn.middle") }
                  ]
                  onChanged: function(v) { if (root.ready) root.svc.setMouseButton(v) }
                }

                ButtonGroup {
                  foreground: root.popFg
                  background: root.popBg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  focusable: false
                  value: root.doubleClick ? "double" : "single"
                  options: [
                    { value: "single", label: strings.t("clicker.type.single") },
                    { value: "double", label: strings.t("clicker.type.double") }
                  ]
                  onChanged: function(v) { if (root.ready) root.svc.setDoubleClick(v === "double") }
                }
              }
            }
          }

          // Stop Condition & Position box
          Rectangle {
            width: parent.width
            implicitHeight: stopCol.implicitHeight + Style.space(16)
            radius: Style.cornerRadius
            color: Util.alpha(root.popFg, 0.04)
            border.width: 1
            border.color: Util.alpha(root.popFg, 0.10)

            Column {
              id: stopCol
              anchors.fill: parent
              anchors.margins: Style.space(8)
              spacing: Style.space(7)

              Text {
                textFormat: Text.PlainText
                text: strings.t("clicker.stopTitle").toUpperCase()
                color: Util.alpha(root.popFg, 0.7)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              ButtonGroup {
                foreground: root.popFg
                background: root.popBg
                accent: root.accent
                fontFamily: root.fontFamily
                fontSize: Style.font.caption
                focusable: false
                value: root.stopMode
                options: [
                  { value: "infinite", label: strings.t("clicker.stop.infinite") },
                  { value: "count", label: strings.t("clicker.stop.count") },
                  { value: "countdown", label: strings.t("clicker.stop.countdown") }
                ]
                onChanged: function(v) { if (root.ready) root.svc.setStopMode(v) }
              }

              Row {
                width: parent.width
                spacing: Style.space(8)

                NumberField {
                  visible: root.stopMode === "count"
                  label: strings.t("clicker.maxClicks")
                  fieldWidth: Style.space(96)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 1
                  to: 1000000
                  stepSize: 50
                  value: root.maxClicks
                  onModified: function(v) { if (root.ready) root.svc.setMaxClicks(v) }
                }

                NumberField {
                  label: strings.t("clicker.delay")
                  fieldWidth: Style.space(96)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 0
                  to: 3600
                  stepSize: 1
                  value: root.delaySeconds
                  onModified: function(v) { if (root.ready) root.svc.setDelaySeconds(v) }
                }
              }

              PanelSeparator { width: parent.width; foreground: root.popFg }

              Item {
                width: parent.width
                height: Math.max(posLbl.implicitHeight, pickBtn.implicitHeight)

                Text {
                  id: posLbl
                  textFormat: Text.PlainText
                  anchors.left: parent.left
                  anchors.verticalCenter: parent.verticalCenter
                  text: strings.t("clicker.posTitle").toUpperCase()
                  color: Util.alpha(root.popFg, 0.7)
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }

                Button {
                  id: pickBtn
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  iconText: "󰆤"
                  text: root.pickCountdown > 0
                    ? strings.t("clicker.picking").arg(root.pickCountdown)
                    : strings.t("clicker.pick")
                  foreground: root.popFg
                  accent: root.accent
                  bordered: true
                  selected: root.pickCountdown > 0
                  fontSize: Style.font.caption
                  iconSize: Style.font.caption
                  horizontalPadding: Style.space(7)
                  verticalPadding: Style.space(3)
                  onClicked: if (root.ready) root.svc.startPickCoordinate()
                }
              }

              Row {
                width: parent.width
                spacing: Style.space(8)

                ButtonGroup {
                  anchors.verticalCenter: parent.verticalCenter
                  foreground: root.popFg
                  background: root.popBg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  focusable: false
                  value: root.positionMode
                  options: [
                    { value: "cursor", label: strings.t("clicker.pos.cursor") },
                    { value: "fixed", label: strings.t("clicker.pos.fixed") }
                  ]
                  onChanged: function(v) { if (root.ready) root.svc.setPositionMode(v) }
                }

                NumberField {
                  visible: root.positionMode === "fixed"
                  label: "X"
                  fieldWidth: Style.space(72)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 0
                  to: 32768
                  stepSize: 10
                  value: root.fixedX
                  onModified: function(v) { if (root.ready) root.svc.setFixedCoords(v, root.fixedY) }
                }

                NumberField {
                  visible: root.positionMode === "fixed"
                  label: "Y"
                  fieldWidth: Style.space(72)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 0
                  to: 32768
                  stepSize: 10
                  value: root.fixedY
                  onModified: function(v) { if (root.ready) root.svc.setFixedCoords(root.fixedX, v) }
                }
              }

              PanelSeparator { width: parent.width; foreground: root.popFg }

              Item {
                width: parent.width
                height: Math.max(hkLbl.implicitHeight, hkStateText.implicitHeight)

                Text {
                  id: hkLbl
                  textFormat: Text.PlainText
                  anchors.left: parent.left
                  anchors.verticalCenter: parent.verticalCenter
                  text: strings.t("rail.hotkeyTitle").toUpperCase()
                  color: Util.alpha(root.popFg, 0.7)
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }

                Text {
                  id: hkStateText
                  textFormat: Text.PlainText
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  text: root.hotkeyStatus === "active"
                    ? strings.t("hotkey.active")
                    : (root.hotkeyStatus === "conflict" ? (strings.t("hotkey.conflict") + ": " + root.hotkeyDetail) : strings.t("hotkey.off"))
                  color: root.hotkeyStatus === "active"
                    ? root.accent
                    : (root.hotkeyStatus === "conflict" ? Commons.Color.urgent : Util.alpha(root.popFg, 0.5))
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
              }

              ButtonGroup {
                foreground: root.popFg
                background: root.popBg
                accent: root.accent
                fontFamily: root.fontFamily
                fontSize: Style.font.caption
                focusable: false
                value: root.hotkeyCombo
                options: [
                  { value: "off", label: strings.t("hotkey.off") },
                  { value: "SUPER + F1", label: "SUPER+F1" },
                  { value: "SUPER + F8", label: "SUPER+F8" },
                  { value: "F8", label: "F8" }
                ]
                onChanged: function(v) { if (root.ready) root.svc.setHotkeyCombo(v) }
              }
            }
          }
        }

        // 3B. COUNTDOWN CONTROLS
        Column {
          visible: root.activeMode === "countdown"
          width: parent.width
          spacing: Style.space(8)

          Rectangle {
            width: parent.width
            implicitHeight: cdCol.implicitHeight + Style.space(16)
            radius: Style.cornerRadius
            color: Util.alpha(root.popFg, 0.04)
            border.width: 1
            border.color: Util.alpha(root.popFg, 0.10)

            Column {
              id: cdCol
              anchors.fill: parent
              anchors.margins: Style.space(8)
              spacing: Style.space(8)

              Text {
                textFormat: Text.PlainText
                text: strings.t("countdown.duration").toUpperCase()
                color: Util.alpha(root.popFg, 0.7)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              Row {
                width: parent.width
                spacing: Style.space(8)

                NumberField {
                  label: strings.t("countdown.hours")
                  fieldWidth: Style.space(98)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 0; to: 23; stepSize: 1
                  value: root.countdownHours
                  onModified: function(v) { if (root.ready) root.svc.setCountdownParts(v, root.countdownMinutes, root.countdownSeconds) }
                }
                NumberField {
                  label: strings.t("countdown.minutes")
                  fieldWidth: Style.space(98)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 0; to: 59; stepSize: 1
                  value: root.countdownMinutes
                  onModified: function(v) { if (root.ready) root.svc.setCountdownParts(root.countdownHours, v, root.countdownSeconds) }
                }
                NumberField {
                  label: strings.t("countdown.seconds")
                  fieldWidth: Style.space(98)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 0; to: 59; stepSize: 5
                  value: root.countdownSeconds
                  onModified: function(v) { if (root.ready) root.svc.setCountdownParts(root.countdownHours, root.countdownMinutes, v) }
                }
              }

              Row {
                spacing: Style.space(5)
                Repeater {
                  model: [
                    { s: 30, label: "30s" },
                    { s: 60, label: "1m" },
                    { s: 300, label: "5m" },
                    { s: 900, label: "15m" },
                    { s: 1800, label: "30m" },
                    { s: 3600, label: "1h" }
                  ]
                  delegate: Button {
                    required property var modelData
                    text: modelData.label
                    foreground: root.popFg
                    accent: root.accent
                    bordered: true
                    selected: !root.countdownActive && (root.countdownHours * 3600 + root.countdownMinutes * 60 + root.countdownSeconds) === modelData.s
                    fontSize: Style.font.caption
                    horizontalPadding: Style.space(8)
                    verticalPadding: Style.space(3)
                    onClicked: if (root.ready) root.svc.applyCountdownPresetSeconds(modelData.s)
                  }
                }
              }
            }
          }

          Rectangle {
            width: parent.width
            implicitHeight: linkCol.implicitHeight + Style.space(16)
            radius: Style.cornerRadius
            color: Util.alpha(root.popFg, 0.04)
            border.width: 1
            border.color: Util.alpha(root.popFg, 0.10)

            Column {
              id: linkCol
              anchors.fill: parent
              anchors.margins: Style.space(8)
              spacing: Style.space(6)

              Text {
                textFormat: Text.PlainText
                text: strings.t("countdown.action").toUpperCase()
                color: Util.alpha(root.popFg, 0.7)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              Dropdown {
                width: parent.width
                foreground: root.popFg
                background: root.popBg
                accent: root.accent
                fontFamily: root.fontFamily
                showLabel: false
                value: root.countdownLink
                options: [
                  { value: "none", label: strings.t("countdown.action.none") },
                  { value: "start_clicker", label: strings.t("countdown.action.start_clicker") },
                  { value: "stop_clicker", label: strings.t("countdown.action.stop_clicker") }
                ]
                onChanged: function(v) { if (root.ready) root.svc.setCountdownLink(v) }
              }
            }
          }
        }

        // 3C. REMIND EVERY CONTROLS
        Column {
          visible: root.activeMode === "remind"
          width: parent.width
          spacing: Style.space(8)

          Rectangle {
            width: parent.width
            implicitHeight: remIntCol.implicitHeight + Style.space(16)
            radius: Style.cornerRadius
            color: Util.alpha(root.popFg, 0.04)
            border.width: 1
            border.color: Util.alpha(root.popFg, 0.10)

            Column {
              id: remIntCol
              anchors.fill: parent
              anchors.margins: Style.space(8)
              spacing: Style.space(6)

              Text {
                textFormat: Text.PlainText
                text: strings.t("remind.every").toUpperCase()
                color: Util.alpha(root.popFg, 0.7)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              Row {
                width: parent.width
                spacing: Style.space(8)

                NumberField {
                  fieldWidth: Style.space(86)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 1
                  to: 999
                  stepSize: 1
                  value: root.reminderValue
                  onModified: function(v) {
                    if (root.ready) root.svc.setReminderConfig(v, root.reminderUnit, root.reminderMessage, root.reminderClickAlso)
                  }
                }

                ButtonGroup {
                  foreground: root.popFg
                  background: root.popBg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  focusable: false
                  value: root.reminderUnit
                  options: [
                    { value: "s", label: strings.t("remind.unit.s") },
                    { value: "m", label: strings.t("remind.unit.m") },
                    { value: "h", label: strings.t("remind.unit.h") }
                  ]
                  onChanged: function(v) {
                    if (root.ready) root.svc.setReminderConfig(root.reminderValue, v, root.reminderMessage, root.reminderClickAlso)
                  }
                }
              }
            }
          }

          Rectangle {
            width: parent.width
            implicitHeight: remMsgCol.implicitHeight + Style.space(16)
            radius: Style.cornerRadius
            color: Util.alpha(root.popFg, 0.04)
            border.width: 1
            border.color: Util.alpha(root.popFg, 0.10)

            Column {
              id: remMsgCol
              anchors.fill: parent
              anchors.margins: Style.space(8)
              spacing: Style.space(6)

              Text {
                textFormat: Text.PlainText
                text: strings.t("remind.message").toUpperCase()
                color: Util.alpha(root.popFg, 0.7)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              TextField {
                id: reminderInput
                width: parent.width
                foreground: root.popFg
                accent: root.accent
                placeholderText: strings.t("remind.placeholder")
                text: root.reminderMessage
                onEditingFinished: {
                  if (root.ready) root.svc.setReminderConfig(root.reminderValue, root.reminderUnit, text, root.reminderClickAlso)
                }
                Keys.onReturnPressed: {
                  if (root.ready) root.svc.setReminderConfig(root.reminderValue, root.reminderUnit, text, root.reminderClickAlso)
                  focus = false
                }
              }

              Item {
                width: parent.width
                height: Math.max(clickAlsoLabel.implicitHeight, clickAlsoSwitch.implicitHeight)

                Text {
                  id: clickAlsoLabel
                  textFormat: Text.PlainText
                  anchors.left: parent.left
                  anchors.verticalCenter: parent.verticalCenter
                  text: strings.t("remind.clickAlso")
                  color: Util.alpha(root.popFg, 0.85)
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                }

                ToggleSwitch {
                  id: clickAlsoSwitch
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  foreground: root.popFg
                  accent: root.accent
                  checked: root.reminderClickAlso
                  onToggled: {
                    if (root.ready) root.svc.setReminderConfig(root.reminderValue, root.reminderUnit, reminderInput.text, !root.reminderClickAlso)
                  }
                }
              }
            }
          }
        }

        // 3D. ALARMS CONTROLS
        Column {
          visible: root.activeMode === "alarm"
          width: parent.width
          spacing: Style.space(8)

          // Add Alarm Card
          Rectangle {
            width: parent.width
            implicitHeight: alarmAddCol.implicitHeight + Style.space(16)
            radius: Style.cornerRadius
            color: Util.alpha(root.popFg, 0.04)
            border.width: 1
            border.color: Util.alpha(root.popFg, 0.10)

            Column {
              id: alarmAddCol
              anchors.fill: parent
              anchors.margins: Style.space(8)
              spacing: Style.space(7)

              Text {
                textFormat: Text.PlainText
                text: strings.t("alarm.newTitle").toUpperCase()
                color: Util.alpha(root.popFg, 0.7)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              Row {
                width: parent.width
                spacing: Style.space(8)

                NumberField {
                  label: strings.t("alarm.hour")
                  fieldWidth: Style.space(82)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 0; to: 23; stepSize: 1
                  value: root.draftAlarmHour
                  onModified: function(v) { root.draftAlarmHour = v }
                }
                NumberField {
                  label: strings.t("alarm.minute")
                  fieldWidth: Style.space(82)
                  foreground: root.popFg
                  accent: root.accent
                  fontFamily: root.fontFamily
                  fontSize: Style.font.bodySmall
                  from: 0; to: 59; stepSize: 1
                  value: root.draftAlarmMinute
                  onModified: function(v) { root.draftAlarmMinute = v }
                }

                Column {
                  spacing: Style.spacing.md
                  Text {
                    textFormat: Text.PlainText
                    text: "Repeat"
                    color: Qt.darker(root.popFg, 1.4)
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                  }
                  ButtonGroup {
                    foreground: root.popFg
                    background: root.popBg
                    accent: root.accent
                    fontFamily: root.fontFamily
                    fontSize: Style.font.caption
                    focusable: false
                    value: root.draftAlarmRepeat
                    options: [
                      { value: "once", label: strings.t("alarm.repeat.once") },
                      { value: "daily", label: strings.t("alarm.repeat.daily") }
                    ]
                    onChanged: function(v) { root.draftAlarmRepeat = v }
                  }
                }
              }

              TextField {
                id: alarmLabelInput
                width: parent.width
                foreground: root.popFg
                accent: root.accent
                placeholderText: strings.t("alarm.labelPlaceholder")
              }

              Text {
                textFormat: Text.PlainText
                text: strings.t("alarm.actionTitle").toUpperCase()
                color: Util.alpha(root.popFg, 0.7)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              Row {
                id: alarmActionRow
                width: parent.width
                spacing: Style.space(6)
                readonly property real btnWidth: (width - spacing * 2) / 3

                Repeater {
                  model: [
                    { value: "none", label: strings.t("alarm.action.none") },
                    { value: "start_clicker", label: strings.t("alarm.action.start_clicker") },
                    { value: "stop_clicker", label: strings.t("alarm.action.stop_clicker") }
                  ]
                  delegate: Button {
                    required property var modelData
                    width: alarmActionRow.btnWidth
                    text: modelData.label
                    foreground: root.popFg
                    accent: root.accent
                    bordered: true
                    selected: root.draftAlarmAction === modelData.value
                    fontSize: Style.font.caption
                    horizontalPadding: Style.space(4)
                    verticalPadding: Style.space(4)
                    onClicked: root.draftAlarmAction = modelData.value
                  }
                }
              }

              Button {
                id: alarmAddBtn
                width: parent.width
                iconText: "󰀤"
                text: strings.t("alarm.add")
                foreground: root.popFg
                accent: root.accent
                bordered: true
                selected: true
                fontSize: Style.font.bodySmall
                iconSize: Style.font.bodySmall
                horizontalPadding: Style.space(10)
                verticalPadding: Style.space(5)
                onClicked: {
                  if (!root.ready) return
                  root.svc.addAlarm(
                    root.draftAlarmHour,
                    root.draftAlarmMinute,
                    alarmLabelInput.text || "Alarm",
                    root.draftAlarmRepeat,
                    root.draftAlarmAction
                  )
                  alarmLabelInput.text = ""
                }
              }
            }
          }

          // Saved Alarms List
          Rectangle {
            width: parent.width
            implicitHeight: alarmListCol.implicitHeight + Style.space(16)
            radius: Style.cornerRadius
            color: Util.alpha(root.popFg, 0.04)
            border.width: 1
            border.color: Util.alpha(root.popFg, 0.10)

            Column {
              id: alarmListCol
              anchors.fill: parent
              anchors.margins: Style.space(8)
              spacing: Style.space(6)

              Text {
                textFormat: Text.PlainText
                text: strings.t("alarm.listTitle").toUpperCase()
                color: Util.alpha(root.popFg, 0.7)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              Text {
                textFormat: Text.PlainText
                visible: root.alarms.length === 0
                text: strings.t("alarm.empty")
                color: Util.alpha(root.popFg, 0.5)
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
              }

              Repeater {
                model: root.alarms.slice(0, 5)
                delegate: Rectangle {
                  required property var modelData
                  width: alarmListCol.width
                  implicitHeight: alarmItemRow.implicitHeight + Style.space(8)
                  radius: Style.cornerRadius
                  color: modelData.enabled ? Util.alpha(root.accent, 0.08) : Util.alpha(root.popFg, 0.03)
                  border.width: 1
                  border.color: modelData.enabled ? Util.alpha(root.accent, 0.35) : Util.alpha(root.popFg, 0.08)

                  Item {
                    id: alarmItemRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Style.space(8)
                    implicitHeight: Math.max(alarmInfoCol.implicitHeight, alarmControlsRow.implicitHeight)

                    Column {
                      id: alarmInfoCol
                      anchors.left: parent.left
                      anchors.right: alarmControlsRow.left
                      anchors.rightMargin: Style.space(8)
                      anchors.verticalCenter: parent.verticalCenter
                      spacing: Style.space(1)

                      Text {
                        textFormat: Text.PlainText
                        text: M.formatAlarmTime(modelData.hour, modelData.minute) + "  ·  " + strings.t("alarm.repeat." + modelData.repeat)
                          + (modelData.action !== "none" ? ("  ·  " + strings.t("alarm.action." + modelData.action)) : "")
                        color: modelData.enabled ? root.popFg : Util.alpha(root.popFg, 0.5)
                        font.family: root.fontFamily
                        font.pixelSize: Style.font.bodySmall
                        font.bold: true
                        elide: Text.ElideRight
                        width: parent.width
                      }
                      Text {
                        textFormat: Text.PlainText
                        text: M.sanitizePlainText(modelData.label, 80)
                        color: Util.alpha(root.popFg, modelData.enabled ? 0.78 : 0.42)
                        font.family: root.fontFamily
                        font.pixelSize: Style.font.caption
                        elide: Text.ElideRight
                        width: parent.width
                      }
                    }

                    Row {
                      id: alarmControlsRow
                      anchors.right: parent.right
                      anchors.verticalCenter: parent.verticalCenter
                      spacing: Style.space(6)

                      ToggleSwitch {
                        anchors.verticalCenter: parent.verticalCenter
                        foreground: root.popFg
                        accent: root.accent
                        checked: !!modelData.enabled
                        onToggled: if (root.ready) root.svc.toggleAlarm(modelData.id)
                      }

                      Button {
                        anchors.verticalCenter: parent.verticalCenter
                        iconText: "󰅖"
                        tooltipText: strings.t("alarm.delete")
                        foreground: root.popFg
                        accent: root.accent
                        bordered: true
                        fontSize: Style.font.caption
                        iconSize: Style.font.caption
                        horizontalPadding: Style.space(5)
                        verticalPadding: Style.space(3)
                        onClicked: if (root.ready) root.svc.deleteAlarm(modelData.id)
                      }
                    }
                  }
                }
              }
            }
          }
        }

        // 3E. TIMER (STOPWATCH) LAPS
        Rectangle {
          visible: root.activeMode === "timer"
          width: parent.width
          implicitHeight: Math.max(Style.space(140), lapsCol.implicitHeight + Style.space(16))
          radius: Style.cornerRadius
          color: Util.alpha(root.popFg, 0.04)
          border.width: 1
          border.color: Util.alpha(root.popFg, 0.10)

          Column {
            id: lapsCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Style.space(8)
            spacing: Style.space(5)

            Text {
              textFormat: Text.PlainText
              text: strings.t("timer.title").toUpperCase()
              color: Util.alpha(root.popFg, 0.7)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }

            Text {
              textFormat: Text.PlainText
              visible: root.stopwatchLaps.length === 0
              text: strings.t("timer.noLaps")
              color: Util.alpha(root.popFg, 0.5)
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
            }

            Repeater {
              model: root.stopwatchLaps.slice(0, 6)
              delegate: Item {
                required property var modelData
                width: lapsCol.width
                height: lapIdxText.implicitHeight + Style.space(2)

                Text {
                  id: lapIdxText
                  textFormat: Text.PlainText
                  anchors.left: parent.left
                  text: strings.t("timer.lapRow").arg(Commons.I18n.formatNumber(modelData.lap))
                  color: Util.alpha(root.popFg, 0.8)
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                }
                Text {
                  textFormat: Text.PlainText
                  anchors.right: parent.right
                  text: M.formatStopwatch(modelData.totalMs) + "  (+" + M.formatStopwatch(modelData.splitMs) + ")"
                  color: root.popFg
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                }
              }
            }
          }
        }

        // 4. Always-visible Background Activity Footer Strip
        Rectangle {
          width: parent.width
          implicitHeight: bgRow.implicitHeight + Style.space(10)
          radius: Style.cornerRadius
          color: Util.alpha(root.popFg, 0.03)
          border.width: 1
          border.color: Util.alpha(root.popFg, 0.09)

          Item {
            id: bgRow
            anchors.fill: parent
            anchors.margins: Style.space(5)
            implicitHeight: Math.max(bgTitle.implicitHeight, bgVal.implicitHeight)

            Text {
              id: bgTitle
              textFormat: Text.PlainText
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              text: strings.t("common.bgActive")
              color: Util.alpha(root.popFg, 0.6)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            Text {
              id: bgVal
              textFormat: Text.PlainText
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: root.backgroundSummary
              color: root.backgroundSummary === strings.t("common.bgNone") ? Util.alpha(root.popFg, 0.45) : root.accent
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }
        }
      }
    }
  }
}
