import XCTest
@testable import Blinders

final class DimmingTests: XCTestCase {
    func testStoredPercentsSnapAndClamp() {
        let percents: [(Int?, Int)] = [
            (nil, 50),
            (0, 0),
            (9, 0),
            (10, 10),
            (15, 10),
            (50, 50),
            (99, 90),
            (100, 100),
            (109, 100),
            (110, 100),
            (-1, 0),
            (-15, 0),
        ]
        for (stored, expected) in percents {
            XCTAssertEqual(normalizedPercent(stored: stored), expected, "percent \(String(describing: stored))")
        }

        let saved: [(Int?, Int, Int)] = [
            (nil, 0, 10),
            (nil, 50, 50),
            (nil, 100, 100),
            (nil, 9, 10),
            (0, 50, 10),
            (9, 50, 10),
            (10, 50, 10),
            (11, 50, 10),
            (19, 50, 10),
            (20, 50, 20),
            (99, 50, 90),
            (100, 50, 100),
            (109, 50, 100),
            (110, 50, 100),
            (-1, 50, 10),
            (-15, 50, 10),
        ]
        for (stored, percent, expected) in saved {
            XCTAssertEqual(
                normalizedSavedPercent(stored: stored, percent: percent),
                expected,
                "saved \(String(describing: stored)) at \(percent)"
            )
        }
    }

    func testLoadingSavedUsesTheSnappedPercentWhenSavedIsMissing() {
        func loaded(_ percent: Int?, _ saved: Int?) -> DimmingState {
            let snapped = normalizedPercent(stored: percent)
            return DimmingState(
                percent: snapped,
                savedPercent: normalizedSavedPercent(stored: saved, percent: snapped)
            )
        }
        XCTAssertEqual(loaded(nil, nil), DimmingState(percent: 50, savedPercent: 50))
        XCTAssertEqual(loaded(0, nil), DimmingState(percent: 0, savedPercent: 10))
        XCTAssertEqual(loaded(100, 15), DimmingState(percent: 100, savedPercent: 10))
        XCTAssertEqual(loaded(95, nil), DimmingState(percent: 90, savedPercent: 90))
    }

    func testToggleEnableAndTurnOff() {
        XCTAssertEqual(
            toggleDimming(DimmingState(percent: 50, savedPercent: 40)),
            DimmingState(percent: 0, savedPercent: 50)
        )
        XCTAssertEqual(
            toggleDimming(DimmingState(percent: 0, savedPercent: 40)),
            DimmingState(percent: 40, savedPercent: 40)
        )
        XCTAssertEqual(
            toggleDimming(DimmingState(percent: 0, savedPercent: 9)),
            DimmingState(percent: 50, savedPercent: 9)
        )
        XCTAssertEqual(
            toggleDimming(DimmingState(percent: 0, savedPercent: 10)),
            DimmingState(percent: 10, savedPercent: 10)
        )
        XCTAssertEqual(
            toggleDimming(DimmingState(percent: 1, savedPercent: 80)),
            DimmingState(percent: 0, savedPercent: 1)
        )

        XCTAssertEqual(
            setDimmingEnabled(DimmingState(percent: 40, savedPercent: 10), on: true),
            DimmingState(percent: 40, savedPercent: 10)
        )
        XCTAssertEqual(
            setDimmingEnabled(DimmingState(percent: 0, savedPercent: 30), on: true),
            DimmingState(percent: 30, savedPercent: 30)
        )
        XCTAssertEqual(
            setDimmingEnabled(DimmingState(percent: 0, savedPercent: 0), on: true),
            DimmingState(percent: 50, savedPercent: 0)
        )
        XCTAssertEqual(
            setDimmingEnabled(DimmingState(percent: -1, savedPercent: 40), on: true),
            DimmingState(percent: -1, savedPercent: 40)
        )
        XCTAssertEqual(
            setDimmingEnabled(DimmingState(percent: 40, savedPercent: 10), on: false),
            DimmingState(percent: 0, savedPercent: 40)
        )
        XCTAssertEqual(
            setDimmingEnabled(DimmingState(percent: 0, savedPercent: 40), on: false),
            DimmingState(percent: 0, savedPercent: 40)
        )
        XCTAssertEqual(
            setDimmingEnabled(DimmingState(percent: -1, savedPercent: 40), on: false),
            DimmingState(percent: -1, savedPercent: 40)
        )

        XCTAssertEqual(
            turnOffDimming(DimmingState(percent: 40, savedPercent: 10)),
            DimmingState(percent: 0, savedPercent: 40)
        )
        XCTAssertEqual(
            turnOffDimming(DimmingState(percent: 0, savedPercent: 40)),
            DimmingState(percent: 0, savedPercent: 40)
        )
        XCTAssertEqual(
            turnOffDimming(DimmingState(percent: 1, savedPercent: 100)),
            DimmingState(percent: 0, savedPercent: 1)
        )
        XCTAssertEqual(setDimmingPercent(DimmingState(percent: 10, savedPercent: 20), value: 70), DimmingState(percent: 70, savedPercent: 70))
        XCTAssertEqual(setDimmingPercent(DimmingState(percent: 70, savedPercent: 70), value: 0), DimmingState(percent: 0, savedPercent: 0))
    }

    func testPrimaryActionClearsAPauseInsteadOfToggling() {
        let paused = primaryDimming(DimmingState(percent: 0, savedPercent: 50), paused: true)
        XCTAssertEqual(paused.state, DimmingState(percent: 0, savedPercent: 50))
        XCTAssertTrue(paused.clearPause)

        let off = primaryDimming(DimmingState(percent: 50, savedPercent: 50), paused: false)
        XCTAssertEqual(off.state, DimmingState(percent: 0, savedPercent: 50))
        XCTAssertFalse(off.clearPause)

        let on = primaryDimming(DimmingState(percent: 0, savedPercent: 9), paused: false)
        XCTAssertEqual(on.state.percent, 50)
        XCTAssertFalse(on.clearPause)
    }

    func testStepSnapsDownToTheTenBelowAndStopsAtZeroAndOneHundred() {
        let cases: [(Int, Int, Int, Int)] = [
            (50, 10, 10, 60),
            (50, 10, 9, 50),
            (50, 10, 0, 50),
            (5, 10, 0, 0),
            (0, 20, 10, 10),
            (0, 20, 9, 0),
            (95, 10, 10, 100),
            (100, 10, 10, 100),
            (10, 40, -10, 0),
            (15, 40, -10, 0),
            (20, 40, -10, 10),
            (0, 40, -10, 0),
            (90, 10, 100, 100),
            (4, 10, 10, 10),
            (-5, 30, -10, 0),
            (55, 10, 10, 60),
        ]
        for (percent, saved, delta, expected) in cases {
            let next = stepDimming(DimmingState(percent: percent, savedPercent: saved), delta: delta)
            XCTAssertEqual(next.percent, expected, "\(percent) +\(delta)")
            if expected > 0 {
                XCTAssertEqual(next.savedPercent, expected, "saved \(percent) +\(delta)")
            } else {
                XCTAssertEqual(next.savedPercent, saved, "saved stays \(percent) +\(delta)")
            }
        }
    }

    func testPreciseScrollAppliesEachNotchBeforeTheNextSnap() {
        var state = DimmingState(percent: 55, savedPercent: 55)
        let up = adjustBrightnessScroll(bucket: 0, delta: 24, precise: true)
        XCTAssertEqual(up.deltas, [10, 10, 10])
        XCTAssertEqual(up.bucket, 0)
        for delta in up.deltas {
            state = stepDimming(state, delta: delta)
        }
        XCTAssertEqual(state, DimmingState(percent: 80, savedPercent: 80))

        var fading = DimmingState(percent: 20, savedPercent: 20)
        let down = adjustBrightnessScroll(bucket: 0, delta: -16, precise: true)
        XCTAssertEqual(down.deltas, [-10, -10])
        XCTAssertEqual(down.bucket, 0)
        for delta in down.deltas {
            fading = stepDimming(fading, delta: delta)
        }
        XCTAssertEqual(fading, DimmingState(percent: 0, savedPercent: 10))
    }

    func testScrollBucketKeepsAPartialNotchAndIgnoresAZeroDelta() {
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 0, delta: 7.5, precise: true),
            ScrollAdjustment(bucket: 7.5, deltas: [])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 0, delta: 8, precise: true),
            ScrollAdjustment(bucket: 0, deltas: [10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 1, delta: 7, precise: true),
            ScrollAdjustment(bucket: 0, deltas: [10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 0, delta: 17, precise: true),
            ScrollAdjustment(bucket: 1, deltas: [10, 10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 0, delta: -8, precise: true),
            ScrollAdjustment(bucket: 0, deltas: [-10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 0, delta: -7.5, precise: true),
            ScrollAdjustment(bucket: -7.5, deltas: [])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: -1, delta: -7, precise: true),
            ScrollAdjustment(bucket: 0, deltas: [-10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 7, delta: -15, precise: true),
            ScrollAdjustment(bucket: 0, deltas: [-10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 7, delta: -20, precise: true),
            ScrollAdjustment(bucket: -5, deltas: [-10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 4, delta: -20, precise: true),
            ScrollAdjustment(bucket: 0, deltas: [-10, -10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 6, delta: 10, precise: true),
            ScrollAdjustment(bucket: 0, deltas: [10, 10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 3, delta: 0, precise: true),
            ScrollAdjustment(bucket: 3, deltas: [])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 7, delta: -1, precise: false),
            ScrollAdjustment(bucket: 7, deltas: [-10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 7, delta: 1, precise: false),
            ScrollAdjustment(bucket: 7, deltas: [10])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 7, delta: 0, precise: false),
            ScrollAdjustment(bucket: 7, deltas: [])
        )
        XCTAssertEqual(
            adjustBrightnessScroll(bucket: 3, delta: 0.0001, precise: false),
            ScrollAdjustment(bucket: 3, deltas: [10])
        )
    }

    func testPauseExpiryMinutesAndDeadline() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertEqual(pauseDeadline(minutes: 10, now: now), now.addingTimeInterval(600))
        XCTAssertEqual(pauseDeadline(minutes: 60, now: now), now.addingTimeInterval(3600))
        XCTAssertEqual(pauseDeadline(minutes: 0, now: now), now)
        XCTAssertEqual(pauseDeadline(minutes: 1, now: now), now.addingTimeInterval(60))

        XCTAssertEqual(pauseSnapshot(until: nil, now: now), PauseSnapshot(active: false, until: nil))
        XCTAssertEqual(pauseSnapshot(until: now, now: now), PauseSnapshot(active: false, until: nil))
        XCTAssertEqual(
            pauseSnapshot(until: now.addingTimeInterval(-1), now: now),
            PauseSnapshot(active: false, until: nil)
        )
        let later = now.addingTimeInterval(1)
        XCTAssertEqual(pauseSnapshot(until: later, now: now), PauseSnapshot(active: true, until: later))

        XCTAssertFalse(pauseIntervalIsOpen(0))
        XCTAssertFalse(pauseIntervalIsOpen(-1))
        XCTAssertTrue(pauseIntervalIsOpen(.leastNonzeroMagnitude))
        XCTAssertTrue(pauseIntervalIsOpen(1))

        let minutes: [(TimeInterval?, Int)] = [
            (nil, 1),
            (0.1, 1),
            (1, 1),
            (59.9, 1),
            (60, 1),
            (60.0001, 2),
            (61, 2),
            (119, 2),
            (120, 2),
            (120.01, 3),
            (-5, 1),
        ]
        for (offset, expected) in minutes {
            let until = offset.map { now.addingTimeInterval($0) }
            XCTAssertEqual(remainingPauseMinutes(until: until, now: now), expected, "offset \(String(describing: offset))")
        }
    }

    func testPresenceKeepsOneSurfaceAndRepairsAStoredPairOfOffs() {
        let stored: [(Bool?, Bool?, PresenceDefaults)] = [
            (nil, nil, PresenceDefaults(menuBar: true, dock: true, shouldStore: false)),
            (true, true, PresenceDefaults(menuBar: true, dock: true, shouldStore: false)),
            (false, true, PresenceDefaults(menuBar: false, dock: true, shouldStore: false)),
            (true, false, PresenceDefaults(menuBar: true, dock: false, shouldStore: false)),
            (false, false, PresenceDefaults(menuBar: true, dock: true, shouldStore: true)),
            (nil, false, PresenceDefaults(menuBar: true, dock: false, shouldStore: false)),
            (false, nil, PresenceDefaults(menuBar: false, dock: true, shouldStore: false)),
            (nil, true, PresenceDefaults(menuBar: true, dock: true, shouldStore: false)),
            (true, nil, PresenceDefaults(menuBar: true, dock: true, shouldStore: false)),
        ]
        for (menu, dock, expected) in stored {
            XCTAssertEqual(initialPresence(menuBarStored: menu, dockStored: dock), expected)
        }
        XCTAssertFalse(launchShowsDock(stored: false))
        XCTAssertTrue(launchShowsDock(stored: nil))
        XCTAssertTrue(launchShowsDock(stored: true))

        let menuChanges: [(Bool, Bool, Bool, PresenceState)] = [
            (true, true, false, PresenceState(menuBar: false, dock: true, rejected: false)),
            (true, false, false, PresenceState(menuBar: true, dock: false, rejected: true)),
            (false, true, false, PresenceState(menuBar: false, dock: true, rejected: false)),
            (false, false, false, PresenceState(menuBar: false, dock: false, rejected: true)),
            (false, false, true, PresenceState(menuBar: true, dock: false, rejected: false)),
            (true, true, true, PresenceState(menuBar: true, dock: true, rejected: false)),
            (false, true, true, PresenceState(menuBar: true, dock: true, rejected: false)),
        ]
        for (menu, dock, on, expected) in menuChanges {
            XCTAssertEqual(setMenuBarPresence(menuBar: menu, dock: dock, on: on), expected)
        }
        XCTAssertEqual(
            setDockPresence(menuBar: false, dock: true, on: false),
            PresenceState(menuBar: false, dock: true, rejected: true)
        )
        XCTAssertEqual(
            setDockPresence(menuBar: true, dock: true, on: false),
            PresenceState(menuBar: true, dock: false, rejected: false)
        )
        XCTAssertEqual(
            setDockPresence(menuBar: true, dock: false, on: true),
            PresenceState(menuBar: true, dock: true, rejected: false)
        )
    }

    func testShadeVisibilityMenuAndHotkeyError() {
        XCTAssertTrue(shouldShowShade(trusted: true, percent: 1, paused: false, fnDown: false))
        XCTAssertTrue(shouldShowShade(trusted: true, percent: 100, paused: false, fnDown: false))
        XCTAssertFalse(shouldShowShade(trusted: true, percent: 0, paused: false, fnDown: false))
        XCTAssertFalse(shouldShowShade(trusted: true, percent: -1, paused: false, fnDown: false))
        XCTAssertFalse(shouldShowShade(trusted: false, percent: 50, paused: false, fnDown: false))
        XCTAssertFalse(shouldShowShade(trusted: true, percent: 50, paused: true, fnDown: false))
        XCTAssertFalse(shouldShowShade(trusted: true, percent: 50, paused: false, fnDown: true))

        XCTAssertEqual(powerMenu(isPaused: true, percent: 0, trusted: false, fnDown: true), .paused)
        XCTAssertEqual(powerMenu(isPaused: true, percent: 80, trusted: true, fnDown: false), .paused)
        XCTAssertEqual(powerMenu(isPaused: false, percent: 1, trusted: true, fnDown: false), .dimming(checked: true))
        XCTAssertEqual(powerMenu(isPaused: false, percent: 1, trusted: true, fnDown: true), .dimming(checked: false))
        XCTAssertEqual(powerMenu(isPaused: false, percent: 1, trusted: false, fnDown: false), .dimming(checked: false))
        XCTAssertEqual(powerMenu(isPaused: false, percent: 0, trusted: true, fnDown: false), .off)
        XCTAssertEqual(powerMenu(isPaused: false, percent: -5, trusted: true, fnDown: false), .off)

        XCTAssertTrue(menuBrightnessIsOff(percent: 0))
        XCTAssertFalse(menuBrightnessIsOff(percent: 1))
        XCTAssertFalse(menuBrightnessIsOff(percent: -1))

        XCTAssertEqual(hotkeyRegistrationError(installStatus: 0, registerStatus: 0), 0)
        XCTAssertEqual(hotkeyRegistrationError(installStatus: -50, registerStatus: 0), -50)
        XCTAssertEqual(hotkeyRegistrationError(installStatus: 0, registerStatus: 5), 5)
        XCTAssertEqual(hotkeyRegistrationError(installStatus: -50, registerStatus: 5), 5)

        XCTAssertEqual(clampedDarkness(10), 10)
        XCTAssertEqual(clampedDarkness(90), 90)
        XCTAssertEqual(clampedDarkness(9), 10)
        XCTAssertEqual(clampedDarkness(91), 90)
        XCTAssertEqual(clampedDarkness(0), 10)
        XCTAssertEqual(clampedDarkness(100), 90)
        XCTAssertEqual(clampedDarkness(-5), 10)
        XCTAssertEqual(displayedDarkness(percent: 0, savedPercent: 40), 40)
        XCTAssertEqual(displayedDarkness(percent: 0, savedPercent: 0), 0)
        XCTAssertEqual(displayedDarkness(percent: 40, savedPercent: 10), 40)
        XCTAssertEqual(displayedDarkness(percent: -1, savedPercent: 40), -1)
        XCTAssertTrue(dimmingEnabled(percent: 1))
        XCTAssertTrue(dimmingEnabled(percent: 100))
        XCTAssertFalse(dimmingEnabled(percent: 0))
        XCTAssertFalse(dimmingEnabled(percent: -1))
        XCTAssertEqual(clampedDarkness(displayedDarkness(percent: 0, savedPercent: 100)), 90)
        XCTAssertEqual(clampedDarkness(displayedDarkness(percent: 47, savedPercent: 10)), 47)
    }

    func testSettingsWindowOpensCenteredOnTheVisibleFrame() {
        XCTAssertEqual(
            settingsWindowOrigin(visibleFrame: CGRect(x: 0, y: 0, width: 1440, height: 900), windowSize: CGSize(width: 760, height: 520)),
            CGPoint(x: 340, y: 190)
        )
        XCTAssertEqual(
            settingsWindowOrigin(visibleFrame: CGRect(x: 100, y: 50, width: 800, height: 600), windowSize: CGSize(width: 200, height: 100)),
            CGPoint(x: 400, y: 300)
        )
        XCTAssertEqual(
            settingsWindowOrigin(visibleFrame: CGRect(x: 0, y: 0, width: 10, height: 10), windowSize: CGSize(width: 1, height: 1)),
            CGPoint(x: 4.5, y: 4.5)
        )
    }
}
