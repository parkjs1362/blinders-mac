import Foundation
import XCTest
@testable import BlindersCore

final class MockClock {
    var now: Date

    init(now: Date) {
        self.now = now
    }

    func advance(seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
    }
}

/// The status item stores and redraws once per returned step. Brightness ends at the same value.
private func applyScrollLikeStatusItem(_ model: inout DimmingModel, delta: Double, precise: Bool) {
    for amount in model.consumeScroll(delta: delta, precise: precise) {
        model.step(delta: amount)
    }
}

final class DimmingModelTests: XCTestCase {
    func testStoredPercentsSnapAndClamp() {
        let cases: [(Int?, Int?, Int, Int)] = [
            (nil, nil, 50, 50),
            (50, 50, 50, 50),
            (55, nil, 50, 50),
            (59, nil, 50, 50),
            (0, nil, 0, 10),
            (9, nil, 0, 10),
            (10, nil, 10, 10),
            (100, nil, 100, 100),
            (105, nil, 100, 100),
            (999, nil, 100, 100),
            (-1, nil, 0, 10),
            (-25, nil, 0, 10),
            (40, 0, 40, 10),
            (40, 4, 40, 10),
            (40, 15, 40, 10),
            (40, 19, 40, 10),
            (40, 20, 40, 20),
            (40, 95, 40, 90),
            (40, 100, 40, 100),
            (40, 150, 40, 100),
            (40, -30, 40, 10),
            (0, 80, 0, 80),
            (0, 85, 0, 80),
            (100, 10, 100, 10),
        ]
        for (stored, saved, percent, savedPercent) in cases {
            let model = DimmingModel(storedPercent: stored, storedSavedPercent: saved)
            XCTAssertEqual(model.percent, percent, "stored \(stored ?? -999)")
            XCTAssertEqual(model.savedPercent, savedPercent, "saved \(saved ?? -999)")
            XCTAssertNil(model.pauseUntil)
            XCTAssertEqual(model.scrollBucket, 0)
        }
    }

    func testPrimaryToggleSavesTheCurrentPercentAndRestoresIt() {
        var model = DimmingModel(storedPercent: 40, storedSavedPercent: 80)
        let clock = MockClock(now: Date(timeIntervalSince1970: 1_700_000_000))
        XCTAssertEqual(model.primaryAction(now: clock.now), .toggled)
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 40)
        XCTAssertFalse(model.isEnabled)
        XCTAssertEqual(model.settingsPercent, 40)

        XCTAssertEqual(model.primaryAction(now: clock.now), .toggled)
        XCTAssertEqual(model.percent, 40)
        XCTAssertEqual(model.savedPercent, 40)
        XCTAssertTrue(model.isEnabled)
        XCTAssertEqual(model.settingsPercent, 40)
    }

    func testTurningOnFallsBackTo50WhenSavedBrightnessIsBelow10() {
        var model = DimmingModel(storedPercent: 40, storedSavedPercent: 40)
        model.setPercent(9)
        model.setEnabled(false)
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 9)

        let now = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertEqual(model.primaryAction(now: now), .toggled)
        XCTAssertEqual(model.percent, 50)
        XCTAssertEqual(model.savedPercent, 9)

        model.setEnabled(false)
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 50)
        model.setEnabled(true)
        XCTAssertEqual(model.percent, 50)
        XCTAssertEqual(model.savedPercent, 50)
    }

    func testPrimaryWhilePausedClearsThePauseWithoutFlippingPower() {
        var model = DimmingModel(storedPercent: 40, storedSavedPercent: 40)
        let clock = MockClock(now: Date(timeIntervalSince1970: 1_700_000_000))
        model.pause(minutes: 10, now: clock.now)
        clock.advance(seconds: 5)

        XCTAssertEqual(model.primaryAction(now: clock.now), .clearedPause)
        XCTAssertEqual(model.percent, 40)
        XCTAssertEqual(model.savedPercent, 40)
        XCTAssertNil(model.pauseUntil)
    }

    func testPrimaryWhilePausedAndOffStaysOff() {
        var model = DimmingModel(storedPercent: 0, storedSavedPercent: 80)
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        model.pause(minutes: 10, now: now)
        XCTAssertEqual(model.primaryAction(now: now.addingTimeInterval(1)), .clearedPause)
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 80)
        XCTAssertNil(model.pauseUntil)
    }

    func testExpiredPauseFallsThroughAndToggles() {
        var model = DimmingModel(storedPercent: 40, storedSavedPercent: 40)
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        model.pause(minutes: 10, now: now)
        XCTAssertEqual(model.primaryAction(now: now.addingTimeInterval(600)), .toggled)
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 40)
        XCTAssertNil(model.pauseUntil)
    }

    func testSetEnabledIsIdempotentAndDoesNotClearAPause() {
        var model = DimmingModel(storedPercent: 40, storedSavedPercent: 10)
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        model.pause(minutes: 10, now: now)
        let until = model.pauseUntil

        model.setEnabled(true)
        XCTAssertEqual(model.percent, 40)
        XCTAssertEqual(model.pauseUntil, until)

        model.setEnabled(false)
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 40)
        XCTAssertEqual(model.pauseUntil, until)
        XCTAssertFalse(model.isEnabled)
        XCTAssertEqual(model.settingsPercent, 40)

        model.setEnabled(false)
        XCTAssertEqual(model.savedPercent, 40)
        XCTAssertEqual(model.percent, 0)

        model.setEnabled(true)
        XCTAssertEqual(model.percent, 40)
        XCTAssertEqual(model.pauseUntil, until)
        XCTAssertFalse(shouldShowShade(trusted: true, percent: model.percent, paused: true, functionKeyDown: false))
    }

    func testSliderWritesTheRawValue() {
        var model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        model.setPercent(73)
        XCTAssertEqual(model.percent, 73)
        XCTAssertEqual(model.savedPercent, 73)
        XCTAssertEqual(model.settingsPercent, 73)
    }

    func testStepSnapsToTensAndKeepsTheSavedValueAtZero() {
        var model = DimmingModel(storedPercent: 50, storedSavedPercent: 80)
        model.step(delta: 10)
        XCTAssertEqual(model.percent, 60)
        XCTAssertEqual(model.savedPercent, 60)

        model = DimmingModel(storedPercent: 50, storedSavedPercent: 80)
        model.step(delta: 9)
        XCTAssertEqual(model.percent, 50)
        XCTAssertEqual(model.savedPercent, 50)

        model = DimmingModel(storedPercent: 50, storedSavedPercent: 80)
        model.step(delta: 15)
        XCTAssertEqual(model.percent, 60)
        XCTAssertEqual(model.savedPercent, 60)

        model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        model.setPercent(95)
        model.step(delta: 10)
        XCTAssertEqual(model.percent, 100)
        XCTAssertEqual(model.savedPercent, 100)

        model.setPercent(95)
        model.step(delta: -10)
        XCTAssertEqual(model.percent, 80)
        XCTAssertEqual(model.savedPercent, 80)

        model.setPercent(15)
        model.step(delta: -10)
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 15)
        XCTAssertEqual(model.primaryAction(now: Date(timeIntervalSince1970: 1_700_000_000)), .toggled)
        XCTAssertEqual(model.percent, 15)

        model.setPercent(15)
        model.step(delta: 10)
        XCTAssertEqual(model.percent, 20)
        XCTAssertEqual(model.savedPercent, 20)

        model = DimmingModel(storedPercent: 0, storedSavedPercent: 30)
        model.step(delta: -10)
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 30)

        model.step(delta: 10)
        XCTAssertEqual(model.percent, 10)
        XCTAssertEqual(model.savedPercent, 10)

        model = DimmingModel(storedPercent: 100, storedSavedPercent: 100)
        model.step(delta: 10)
        XCTAssertEqual(model.percent, 100)
        XCTAssertEqual(model.savedPercent, 100)

        model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        model.setPercent(55)
        model.step(delta: 0)
        XCTAssertEqual(model.percent, 50)
        XCTAssertEqual(model.savedPercent, 50)
    }

    func testTurnOffClearsThePauseAndSavesAPositivePercent() {
        var model = DimmingModel(storedPercent: 40, storedSavedPercent: 10)
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        model.pause(minutes: 60, now: now)
        model.turnOff()
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 40)
        XCTAssertNil(model.pauseUntil)

        model = DimmingModel(storedPercent: 0, storedSavedPercent: 80)
        model.pause(minutes: 10, now: now)
        model.turnOff()
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 80)
        XCTAssertNil(model.pauseUntil)

        model.setPercent(15)
        model.turnOff()
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 15)
    }

    func testPauseDeadlineAndRemainingMinutes() {
        var model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        let clock = MockClock(now: Date(timeIntervalSince1970: 1_700_000_000))
        XCTAssertEqual(model.remainingMinutes(now: clock.now), 1)
        XCTAssertFalse(model.isPaused(now: clock.now))

        model.pause(minutes: 10, now: clock.now)
        XCTAssertEqual(model.pauseUntil, clock.now.addingTimeInterval(600))
        XCTAssertEqual(model.remainingMinutes(now: clock.now), 10)
        XCTAssertTrue(model.isPaused(now: clock.now))

        model.pause(minutes: 60, now: clock.now)
        XCTAssertEqual(model.pauseUntil, clock.now.addingTimeInterval(3600))
        XCTAssertEqual(model.remainingMinutes(now: clock.now), 60)

        let readings: [(TimeInterval, Int)] = [
            (0, 60),
            (3600 - 599, 10),
            (3600 - 541, 10),
            (3600 - 540, 9),
            (3600 - 61, 2),
            (3600 - 60, 1),
            (3600 - 1, 1),
        ]
        for (elapsed, minutes) in readings {
            XCTAssertEqual(
                model.remainingMinutes(now: clock.now.addingTimeInterval(elapsed)),
                minutes,
                "elapsed \(elapsed)"
            )
        }

        model.pause(minutes: 1, now: clock.now)
        XCTAssertEqual(model.remainingMinutes(now: clock.now.addingTimeInterval(0.4)), 1)
        XCTAssertTrue(model.isPaused(now: clock.now.addingTimeInterval(0.4)))
    }

    func testIsPausedClearsAnExpiredDeadlineOnce() {
        var model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        model.pause(minutes: 10, now: now)
        let until = model.pauseUntil

        XCTAssertTrue(model.isPaused(now: now.addingTimeInterval(600).addingTimeInterval(-0.001)))
        XCTAssertEqual(model.pauseUntil, until)

        XCTAssertFalse(model.isPaused(now: now.addingTimeInterval(600)))
        XCTAssertNil(model.pauseUntil)
        XCTAssertFalse(model.isPaused(now: now.addingTimeInterval(10_000)))
        XCTAssertNil(model.pauseUntil)

        model.pause(minutes: 10, now: now)
        XCTAssertEqual(model.remainingMinutes(now: now.addingTimeInterval(700)), 1)
    }

    func testSetPercentDuringAPauseKeepsTheDeadline() {
        var model = DimmingModel(storedPercent: 40, storedSavedPercent: 40)
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        model.pause(minutes: 10, now: now)
        model.setPercent(70)
        XCTAssertEqual(model.percent, 70)
        XCTAssertEqual(model.pauseUntil, now.addingTimeInterval(600))
    }

    func testPreciseScrollStepsEveryEightPoints() {
        var model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        XCTAssertEqual(model.consumeScroll(delta: 7, precise: true), [])
        XCTAssertEqual(model.scrollBucket, 7)
        XCTAssertEqual(model.percent, 50)

        XCTAssertEqual(model.consumeScroll(delta: 1, precise: true), [10])
        XCTAssertEqual(model.scrollBucket, 0)
        XCTAssertEqual(model.percent, 50)

        model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        XCTAssertEqual(model.consumeScroll(delta: 8, precise: true), [10])
        XCTAssertEqual(model.scrollBucket, 0)

        XCTAssertEqual(model.consumeScroll(delta: 16, precise: true), [10, 10])
        XCTAssertEqual(model.scrollBucket, 0)
        XCTAssertEqual(model.consumeScroll(delta: 17, precise: true), [10, 10])
        XCTAssertEqual(model.scrollBucket, 1)

        model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        XCTAssertEqual(model.consumeScroll(delta: -7.999, precise: true), [])
        XCTAssertEqual(model.scrollBucket, -7.999, accuracy: 0.000_001)
        model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        XCTAssertEqual(model.consumeScroll(delta: -8, precise: true), [-10])
        XCTAssertEqual(model.scrollBucket, 0)
        XCTAssertEqual(model.consumeScroll(delta: -17, precise: true), [-10, -10])
        XCTAssertEqual(model.scrollBucket, -1)
    }

    func testPreciseScrollCanCrossFromARemainder() {
        var model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        _ = model.consumeScroll(delta: 6, precise: true)
        XCTAssertEqual(model.consumeScroll(delta: -20, precise: true), [-10])
        XCTAssertEqual(model.scrollBucket, -6)

        model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        _ = model.consumeScroll(delta: 4, precise: true)
        XCTAssertEqual(model.consumeScroll(delta: 20, precise: true), [10, 10, 10])
        XCTAssertEqual(model.scrollBucket, 0)
    }

    func testClickyScrollStepsOnceAndLeavesTheBucketAlone() {
        var model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        _ = model.consumeScroll(delta: 7, precise: true)
        XCTAssertEqual(model.consumeScroll(delta: 100, precise: false), [10])
        XCTAssertEqual(model.scrollBucket, 7)
        XCTAssertEqual(model.consumeScroll(delta: -1, precise: false), [-10])
        XCTAssertEqual(model.scrollBucket, 7)
        XCTAssertEqual(model.consumeScroll(delta: 0, precise: false), [])
        XCTAssertEqual(model.consumeScroll(delta: -0.0, precise: false), [])
        XCTAssertEqual(model.percent, 50)
    }

    func testScrollStepsClampAtBothEnds() {
        var model = DimmingModel(storedPercent: 50, storedSavedPercent: 50)
        applyScrollLikeStatusItem(&model, delta: 40, precise: true)
        XCTAssertEqual(model.percent, 100)
        XCTAssertEqual(model.savedPercent, 100)

        model = DimmingModel(storedPercent: 80, storedSavedPercent: 80)
        applyScrollLikeStatusItem(&model, delta: 40, precise: true)
        XCTAssertEqual(model.percent, 100)
        XCTAssertEqual(model.savedPercent, 100)

        model = DimmingModel(storedPercent: 20, storedSavedPercent: 20)
        applyScrollLikeStatusItem(&model, delta: -24, precise: true)
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 10)

        model = DimmingModel(storedPercent: 100, storedSavedPercent: 100)
        applyScrollLikeStatusItem(&model, delta: 100, precise: false)
        XCTAssertEqual(model.percent, 100)

        model = DimmingModel(storedPercent: 0, storedSavedPercent: 30)
        applyScrollLikeStatusItem(&model, delta: -5, precise: false)
        XCTAssertEqual(model.percent, 0)
        XCTAssertEqual(model.savedPercent, 30)
    }
}
