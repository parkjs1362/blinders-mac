import CoreGraphics
import XCTest
@testable import Blinders

final class LogicTests: XCTestCase {
    func testLanguageCodeUsesTheFirstPreferredTag() {
        XCTAssertEqual(languageCode(preferredFirst: nil), "en")
        XCTAssertEqual(languageCode(preferredFirst: "en-US"), "en")
        XCTAssertEqual(languageCode(preferredFirst: "pt-BR"), "en")
        XCTAssertEqual(languageCode(preferredFirst: ""), "en")
        XCTAssertEqual(languageCode(preferredFirst: "ko-KR"), "ko")
        XCTAssertEqual(languageCode(preferredFirst: "KO"), "ko")
        XCTAssertEqual(languageCode(preferredFirst: "ja-JP"), "ja")
        XCTAssertEqual(languageCode(preferredFirst: "zh-Hans-CN"), "zh")
        XCTAssertEqual(languageCode(preferredFirst: "zh-Hant-TW"), "zh")
        XCTAssertEqual(languageCode(preferredFirst: "es-MX"), "es")
        XCTAssertEqual(languageCode(preferredFirst: "de-DE"), "de")
        XCTAssertEqual(languageCode(preferredFirst: "fr-CA"), "fr")
    }

    func testPercentLoadingSnapsToTenths() {
        XCTAssertEqual(initialPercent(stored: nil), 50)
        XCTAssertEqual(initialPercent(stored: 50), 50)
        XCTAssertEqual(initialPercent(stored: 95), 90)
        XCTAssertEqual(initialPercent(stored: 100), 100)
        XCTAssertEqual(initialPercent(stored: 9), 0)
        XCTAssertEqual(initialPercent(stored: -25), 0)

        XCTAssertEqual(initialSavedPercent(stored: nil, percent: 50), 50)
        XCTAssertEqual(initialSavedPercent(stored: nil, percent: 0), 10)
        XCTAssertEqual(initialSavedPercent(stored: 0, percent: 50), 10)
        XCTAssertEqual(initialSavedPercent(stored: 14, percent: 50), 10)
        XCTAssertEqual(initialSavedPercent(stored: 95, percent: 50), 90)
        XCTAssertEqual(initialSavedPercent(stored: 100, percent: 0), 100)
    }

    func testSliderAndRestoreStayInsideTheLiveRange() {
        XCTAssertEqual(darknessSliderValue(0), 10)
        XCTAssertEqual(darknessSliderValue(9), 10)
        XCTAssertEqual(darknessSliderValue(10), 10)
        XCTAssertEqual(darknessSliderValue(50), 50)
        XCTAssertEqual(darknessSliderValue(90), 90)
        XCTAssertEqual(darknessSliderValue(91), 90)
        XCTAssertEqual(darknessSliderValue(100), 90)

        XCTAssertEqual(percentWhenEnabled(savedPercent: 50), 50)
        XCTAssertEqual(percentWhenEnabled(savedPercent: 10), 10)
        XCTAssertEqual(percentWhenEnabled(savedPercent: 9), 50)
        XCTAssertEqual(percentWhenEnabled(savedPercent: 0), 50)
        XCTAssertEqual(percentWhenEnabled(savedPercent: 100), 100)

        XCTAssertEqual(steppedPercent(percent: 50, delta: 10), 60)
        XCTAssertEqual(steppedPercent(percent: 50, delta: -10), 40)
        XCTAssertEqual(steppedPercent(percent: 0, delta: -10), 0)
        XCTAssertEqual(steppedPercent(percent: 100, delta: 10), 100)
        XCTAssertEqual(steppedPercent(percent: 95, delta: 10), 100)
        XCTAssertEqual(steppedPercent(percent: 5, delta: 10), 10)
    }

    func testBothPresenceSwitchesCannotStayOff() {
        XCTAssertEqual(presenceFlags(menuBarStored: nil, dockStored: nil).menuBar, true)
        XCTAssertEqual(presenceFlags(menuBarStored: nil, dockStored: nil).dock, true)
        XCTAssertEqual(presenceFlags(menuBarStored: false, dockStored: false).menuBar, true)
        XCTAssertEqual(presenceFlags(menuBarStored: false, dockStored: false).dock, true)
        XCTAssertEqual(presenceFlags(menuBarStored: false, dockStored: true).menuBar, false)
        XCTAssertEqual(presenceFlags(menuBarStored: false, dockStored: true).dock, true)
        XCTAssertEqual(presenceFlags(menuBarStored: true, dockStored: false).menuBar, true)
        XCTAssertEqual(presenceFlags(menuBarStored: true, dockStored: false).dock, false)
    }

    func testDimTargetFollowsTheFrontWindow() {
        XCTAssertEqual(dimTarget(bundleID: "com.apple.Safari", windowID: 5), .behind(5))
        XCTAssertEqual(dimTarget(bundleID: "com.apple.finder", windowID: 7), .behind(7))
        XCTAssertEqual(dimTarget(bundleID: "com.apple.finder", windowID: nil), .hidden)
        XCTAssertEqual(dimTarget(bundleID: "com.apple.finder", windowID: 0), .hidden)
        XCTAssertEqual(dimTarget(bundleID: "com.google.Chrome", windowID: nil), .coverAll)
        XCTAssertEqual(dimTarget(bundleID: "com.google.Chrome", windowID: 0), .coverAll)
        XCTAssertEqual(dimTarget(bundleID: nil, windowID: nil), .coverAll)
        XCTAssertEqual(dimTarget(bundleID: "", windowID: nil), .coverAll)
        XCTAssertTrue(runDimTargetSelfCheck())
    }

    func testCoverageNeedsMoreThanNinetyPercentAndKeepsTheFirstDisplay() {
        let display = CGRect(x: 0, y: 0, width: 1000, height: 1000)
        XCTAssertFalse(coversMostOfDisplay(window: CGRect(x: 0, y: 0, width: 900, height: 1000), display: display))
        XCTAssertTrue(coversMostOfDisplay(window: CGRect(x: 0, y: 0, width: 901, height: 1000), display: display))
        XCTAssertTrue(coversMostOfDisplay(window: CGRect(x: -10, y: -10, width: 1200, height: 1200), display: display))
        XCTAssertFalse(coversMostOfDisplay(window: CGRect(x: 2000, y: 0, width: 100, height: 100), display: display))
        XCTAssertFalse(coversMostOfDisplay(window: CGRect(x: 0, y: 0, width: 100, height: 100), display: .zero))

        let second = CGRect(x: 1000, y: 0, width: 1000, height: 1000)
        let both = CGRect(x: 0, y: 0, width: 2000, height: 1000)
        XCTAssertEqual(firstCoveredDisplayIndex(window: both, displays: [display, second]), 0)
        XCTAssertEqual(
            firstCoveredDisplayIndex(window: CGRect(x: 1000, y: 0, width: 1000, height: 1000), displays: [display, second]),
            1
        )
        XCTAssertNil(firstCoveredDisplayIndex(window: both, displays: []))
        XCTAssertNil(firstCoveredDisplayIndex(window: CGRect(x: 0, y: 0, width: 100, height: 100), displays: [display]))
    }

    func testPauseLabelRoundsUpToAMinute() {
        XCTAssertEqual(remainingPauseMinutes(secondsRemaining: nil), 1)
        XCTAssertEqual(remainingPauseMinutes(secondsRemaining: 0), 1)
        XCTAssertEqual(remainingPauseMinutes(secondsRemaining: -4), 1)
        XCTAssertEqual(remainingPauseMinutes(secondsRemaining: 1), 1)
        XCTAssertEqual(remainingPauseMinutes(secondsRemaining: 60), 1)
        XCTAssertEqual(remainingPauseMinutes(secondsRemaining: 60.01), 2)
        XCTAssertEqual(remainingPauseMinutes(secondsRemaining: 120), 2)
        XCTAssertEqual(remainingPauseMinutes(secondsRemaining: 120.01), 3)
    }

    func testShadeAlphaAndDimGate() {
        XCTAssertEqual(shadeAlpha(percent: 0), 0, accuracy: 0.000_0001)
        XCTAssertEqual(shadeAlpha(percent: 50), 0.5, accuracy: 0.000_0001)
        XCTAssertEqual(shadeAlpha(percent: 90), 0.9, accuracy: 0.000_0001)
        XCTAssertEqual(shadeAlpha(percent: 100), 1, accuracy: 0.000_0001)

        XCTAssertTrue(shouldDim(trusted: true, percent: 10, paused: false, functionKeyDown: false))
        XCTAssertTrue(shouldDim(trusted: true, percent: 1, paused: false, functionKeyDown: false))
        XCTAssertFalse(shouldDim(trusted: true, percent: 0, paused: false, functionKeyDown: false))
        XCTAssertFalse(shouldDim(trusted: false, percent: 50, paused: false, functionKeyDown: false))
        XCTAssertFalse(shouldDim(trusted: true, percent: 50, paused: true, functionKeyDown: false))
        XCTAssertFalse(shouldDim(trusted: true, percent: 50, paused: false, functionKeyDown: true))
    }

    func testWindowFrameFlipAndSizeFloor() {
        let flipped = flippedAppKitFrame(
            ax: CGRect(x: 100, y: 40, width: 200, height: 50),
            primaryHeight: 1080
        )
        XCTAssertEqual(flipped, CGRect(x: 100, y: 990, width: 200, height: 50))

        let noPrimary = flippedAppKitFrame(
            ax: CGRect(x: 10, y: 20, width: 30, height: 40),
            primaryHeight: 40
        )
        XCTAssertEqual(noPrimary, CGRect(x: 10, y: -20, width: 30, height: 40))

        let rounded = roundRect(CGRect(x: 1.5, y: -1.5, width: 1.2, height: 2.5))
        XCTAssertEqual(rounded, CGRect(x: 2, y: -2, width: 1, height: 3))

        XCTAssertTrue(isDrawableWindowSize(width: 2, height: 2))
        XCTAssertFalse(isDrawableWindowSize(width: 1.9, height: 10))
        XCTAssertFalse(isDrawableWindowSize(width: 2, height: 1.99))
        XCTAssertFalse(isDrawableWindowSize(width: -4, height: 4))
    }
}
