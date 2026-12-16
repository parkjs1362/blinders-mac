import XCTest
@testable import BlindersCore

final class ShadeTests: XCTestCase {
    func testShadeAlphaIsPercentOver100() {
        XCTAssertEqual(shadeAlpha(percent: 0), 0)
        XCTAssertEqual(shadeAlpha(percent: 50), 0.5)
        XCTAssertEqual(shadeAlpha(percent: 100), 1)
        XCTAssertEqual(shadeAlpha(percent: 10), 0.1, accuracy: 0.000_000_1)
    }

    func testFadeInStartsOnlyWhenTheShadeWasHidden() {
        XCTAssertTrue(overlayShouldFadeIn(animated: true, effectOn: false))
        XCTAssertFalse(overlayShouldFadeIn(animated: true, effectOn: true))
        XCTAssertFalse(overlayShouldFadeIn(animated: false, effectOn: false))
        XCTAssertFalse(overlayShouldFadeIn(animated: false, effectOn: true))
    }

    func testAWindowFadesInBelowOnePercentAlphaUnlessMotionIsReduced() {
        XCTAssertTrue(windowShouldFade(fadeIn: true, alpha: 0, reduceMotion: false))
        XCTAssertTrue(windowShouldFade(fadeIn: true, alpha: 0.009, reduceMotion: false))
        XCTAssertFalse(windowShouldFade(fadeIn: true, alpha: 0.01, reduceMotion: false))
        XCTAssertFalse(windowShouldFade(fadeIn: true, alpha: 0, reduceMotion: true))
        XCTAssertFalse(windowShouldFade(fadeIn: false, alpha: 0, reduceMotion: false))
    }

    func testFadeOutRequiresAnActiveAnimatedShadeAndNormalMotion() {
        let cases: [(Bool, Bool, Bool, Bool)] = [
            (true, true, false, true),
            (true, true, true, false),
            (true, false, false, false),
            (false, true, false, false),
            (false, false, false, false),
            (false, false, true, false),
            (true, false, true, false),
            (false, true, true, false),
        ]
        for (animated, effectOn, reduceMotion, expected) in cases {
            XCTAssertEqual(
                overlayShouldFadeOut(animated: animated, effectOn: effectOn, reduceMotion: reduceMotion),
                expected
            )
        }
    }

    func testAVisibleWindowFadesOutOnlyAboveOnePercentAlpha() {
        XCTAssertFalse(windowShouldFadeOut(fadeOut: true, isVisible: true, alpha: 0.01))
        XCTAssertTrue(windowShouldFadeOut(fadeOut: true, isVisible: true, alpha: 0.010_001))
        XCTAssertFalse(windowShouldFadeOut(fadeOut: true, isVisible: false, alpha: 1))
        XCTAssertFalse(windowShouldFadeOut(fadeOut: false, isVisible: true, alpha: 1))
    }

    func testANewerHideCancelsAnOlderCompletion() {
        var generation = HideGeneration()
        XCTAssertFalse(generation.isCurrent(1))
        let first = generation.next()
        XCTAssertEqual(first, 1)
        XCTAssertTrue(generation.isCurrent(first))
        let second = generation.next()
        XCTAssertEqual(second, 2)
        XCTAssertFalse(generation.isCurrent(first))
        XCTAssertTrue(generation.isCurrent(second))
    }

    func testShadeShowsOnlyWhenTrustedBrightUnpausedAndTheFunctionKeyIsUp() {
        XCTAssertTrue(shouldShowShade(trusted: true, percent: 50, paused: false, functionKeyDown: false))
        XCTAssertTrue(shouldShowShade(trusted: true, percent: 1, paused: false, functionKeyDown: false))
        XCTAssertTrue(shouldShowShade(trusted: true, percent: 100, paused: false, functionKeyDown: false))
        XCTAssertFalse(shouldShowShade(trusted: false, percent: 50, paused: false, functionKeyDown: false))
        XCTAssertFalse(shouldShowShade(trusted: true, percent: 0, paused: false, functionKeyDown: false))
        XCTAssertFalse(shouldShowShade(trusted: true, percent: -1, paused: false, functionKeyDown: false))
        XCTAssertFalse(shouldShowShade(trusted: true, percent: 50, paused: true, functionKeyDown: false))
        XCTAssertFalse(shouldShowShade(trusted: true, percent: 50, paused: false, functionKeyDown: true))
    }

    func testMenuPowerLooksOnOnlyWhenTrustedAndTheFunctionKeyIsUp() {
        XCTAssertTrue(menuShowsActive(trusted: true, functionKeyDown: false))
        XCTAssertFalse(menuShowsActive(trusted: false, functionKeyDown: false))
        XCTAssertFalse(menuShowsActive(trusted: true, functionKeyDown: true))
        XCTAssertFalse(menuShowsActive(trusted: false, functionKeyDown: true))
    }

    func testBrightnessReadoutIsOffOnlyAtZero() {
        XCTAssertEqual(brightnessReadout(percent: 0), .off)
        XCTAssertEqual(brightnessReadout(percent: 1), .level(1))
        XCTAssertEqual(brightnessReadout(percent: 100), .level(100))
        XCTAssertEqual(brightnessReadout(percent: -1), .level(-1))
    }

    func testDarknessSliderClampsToThePanelRangeWithoutSnapping() {
        XCTAssertEqual(clampedDarkness(9), 10)
        XCTAssertEqual(clampedDarkness(10), 10)
        XCTAssertEqual(clampedDarkness(47), 47)
        XCTAssertEqual(clampedDarkness(90), 90)
        XCTAssertEqual(clampedDarkness(91), 90)
        XCTAssertEqual(clampedDarkness(0), 10)
        XCTAssertEqual(clampedDarkness(100), 90)
        XCTAssertEqual(clampedDarkness(-4), 10)
    }

    func testHotkeyRegistrationErrorPrefersTheRegisterStatus() {
        XCTAssertEqual(hotkeyRegistrationError(installStatus: 0, registerStatus: 0), 0)
        XCTAssertEqual(hotkeyRegistrationError(installStatus: -50, registerStatus: 0), -50)
        XCTAssertEqual(hotkeyRegistrationError(installStatus: 0, registerStatus: 5), 5)
        XCTAssertEqual(hotkeyRegistrationError(installStatus: -50, registerStatus: 5), 5)
    }
}
