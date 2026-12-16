import CoreGraphics
import Foundation

func copyLanguageCode(_ preferred: String?) -> String {
    let lang = preferred?.lowercased() ?? "en"
    if lang.hasPrefix("ko") { return "ko" }
    if lang.hasPrefix("ja") { return "ja" }
    if lang.hasPrefix("zh") { return "zh" }
    if lang.hasPrefix("es") { return "es" }
    if lang.hasPrefix("de") { return "de" }
    if lang.hasPrefix("fr") { return "fr" }
    return "en"
}

func normalizedPercent(stored: Int?) -> Int {
    let initial = ((stored ?? 50) / 10) * 10
    return min(100, max(0, initial))
}

func normalizedSavedPercent(stored: Int?, percent: Int) -> Int {
    let savedInitial = ((stored ?? max(percent, 10)) / 10) * 10
    return min(100, max(10, savedInitial))
}

struct PresenceDefaults: Equatable {
    var menuBar: Bool
    var dock: Bool
    var shouldStore: Bool
}

func initialPresence(menuBarStored: Bool?, dockStored: Bool?) -> PresenceDefaults {
    var menuBarOn = menuBarStored ?? true
    var dockOn = dockStored ?? true
    if !menuBarOn && !dockOn {
        menuBarOn = true
        dockOn = true
    }
    return PresenceDefaults(
        menuBar: menuBarOn,
        dock: dockOn,
        shouldStore: menuBarStored == false && dockStored == false
    )
}

struct PresenceState: Equatable {
    var menuBar: Bool
    var dock: Bool
    var rejected: Bool
}

func setMenuBarPresence(menuBar: Bool, dock: Bool, on: Bool) -> PresenceState {
    guard on || dock else {
        return PresenceState(menuBar: menuBar, dock: dock, rejected: true)
    }
    return PresenceState(menuBar: on, dock: dock, rejected: false)
}

func setDockPresence(menuBar: Bool, dock: Bool, on: Bool) -> PresenceState {
    guard on || menuBar else {
        return PresenceState(menuBar: menuBar, dock: dock, rejected: true)
    }
    return PresenceState(menuBar: menuBar, dock: on, rejected: false)
}

struct DimmingState: Equatable {
    var percent: Int
    var savedPercent: Int
}

func toggleDimming(_ state: DimmingState) -> DimmingState {
    var state = state
    if state.percent == 0 {
        state.percent = state.savedPercent >= 10 ? state.savedPercent : 50
    } else {
        state.savedPercent = state.percent
        state.percent = 0
    }
    return state
}

func setDimmingEnabled(_ state: DimmingState, on: Bool) -> DimmingState {
    var state = state
    if on {
        if state.percent == 0 { state.percent = state.savedPercent >= 10 ? state.savedPercent : 50 }
    } else if state.percent > 0 {
        state.savedPercent = state.percent
        state.percent = 0
    }
    return state
}

func stepDimming(_ state: DimmingState, delta: Int) -> DimmingState {
    var state = state
    let snapped = min(100, max(0, ((state.percent + delta) / 10) * 10))
    if snapped > 0 { state.savedPercent = snapped }
    state.percent = snapped
    return state
}

func turnOffDimming(_ state: DimmingState) -> DimmingState {
    var state = state
    if state.percent > 0 { state.savedPercent = state.percent }
    state.percent = 0
    return state
}

func setDimmingPercent(_ state: DimmingState, value: Int) -> DimmingState {
    DimmingState(percent: value, savedPercent: value)
}

struct PrimaryDimming: Equatable {
    var state: DimmingState
    var clearPause: Bool
}

func primaryDimming(_ state: DimmingState, paused: Bool) -> PrimaryDimming {
    if paused { return PrimaryDimming(state: state, clearPause: true) }
    return PrimaryDimming(state: toggleDimming(state), clearPause: false)
}

func pauseDeadline(minutes: Int, now: Date) -> Date {
    now.addingTimeInterval(Double(minutes) * 60)
}

struct PauseSnapshot: Equatable {
    var active: Bool
    var until: Date?
}

func pauseSnapshot(until: Date?, now: Date) -> PauseSnapshot {
    guard let until else { return PauseSnapshot(active: false, until: nil) }
    if until.timeIntervalSince(now) <= 0 {
        return PauseSnapshot(active: false, until: nil)
    }
    return PauseSnapshot(active: true, until: until)
}

func remainingPauseMinutes(until: Date?, now: Date) -> Int {
    guard let until else { return 1 }
    let seconds = max(1, until.timeIntervalSince(now))
    return max(1, Int((seconds / 60).rounded(.up)))
}

func pauseIntervalIsOpen(_ left: TimeInterval) -> Bool {
    left > 0
}

struct ScrollAdjustment: Equatable {
    var bucket: CGFloat
    var deltas: [Int]
}

func adjustBrightnessScroll(bucket: CGFloat, delta: CGFloat, precise: Bool) -> ScrollAdjustment {
    if precise {
        var bucket = bucket + delta
        var deltas: [Int] = []
        while bucket >= 8 {
            bucket -= 8
            deltas.append(10)
        }
        while bucket <= -8 {
            bucket += 8
            deltas.append(-10)
        }
        return ScrollAdjustment(bucket: bucket, deltas: deltas)
    }
    if delta > 0 { return ScrollAdjustment(bucket: bucket, deltas: [10]) }
    if delta < 0 { return ScrollAdjustment(bucket: bucket, deltas: [-10]) }
    return ScrollAdjustment(bucket: bucket, deltas: [])
}

func shouldShowShade(trusted: Bool, percent: Int, paused: Bool, fnDown: Bool) -> Bool {
    trusted && percent > 0 && !paused && !fnDown
}

enum PowerMenu: Equatable {
    case paused
    case dimming(checked: Bool)
    case off
}

func powerMenu(isPaused: Bool, percent: Int, trusted: Bool, fnDown: Bool) -> PowerMenu {
    if isPaused { return .paused }
    if percent > 0 { return .dimming(checked: trusted && !fnDown) }
    return .off
}

func menuBrightnessIsOff(percent: Int) -> Bool {
    percent == 0
}

func clampedDarkness(_ percent: Int) -> Int {
    min(90, max(10, percent))
}

func displayedDarkness(percent: Int, savedPercent: Int) -> Int {
    percent == 0 ? savedPercent : percent
}

func dimmingEnabled(percent: Int) -> Bool {
    percent > 0
}

func hotkeyRegistrationError(installStatus: Int32, registerStatus: Int32) -> Int32 {
    registerStatus == 0 ? installStatus : registerStatus
}

func launchShowsDock(stored: Bool?) -> Bool {
    stored ?? true
}

func settingsWindowOrigin(visibleFrame: CGRect, windowSize: CGSize) -> CGPoint {
    CGPoint(
        x: visibleFrame.midX - windowSize.width / 2,
        y: visibleFrame.midY - windowSize.height / 2
    )
}
