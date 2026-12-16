import AppKit
import XCTest
@testable import Blinders

final class FrameAndShadeTests: XCTestCase {
    func testWindowFrameRejectsAnythingUnderTwoPoints() {
        XCTAssertEqual(
            windowFrameIfUsable(position: CGPoint(x: 3, y: -4), size: CGSize(width: 2, height: 2)),
            CGRect(x: 3, y: -4, width: 2, height: 2)
        )
        XCTAssertNil(windowFrameIfUsable(position: .zero, size: CGSize(width: 1.999, height: 2)))
        XCTAssertNil(windowFrameIfUsable(position: .zero, size: CGSize(width: 2, height: 1.999)))
        XCTAssertNil(windowFrameIfUsable(position: .zero, size: CGSize(width: 0, height: 10)))
        XCTAssertNil(windowFrameIfUsable(position: .zero, size: CGSize(width: 10, height: 0)))
        XCTAssertNil(windowFrameIfUsable(position: .zero, size: CGSize(width: -1, height: 10)))
    }

    func testAppKitFrameFlipsFromTheTopOfThePrimaryDisplayAndThenRounds() {
        let ax = CGRect(x: 10, y: 20, width: 100, height: 50)
        XCTAssertEqual(
            appKitFrame(fromAX: ax, primaryHeight: 1000),
            CGRect(x: 10, y: 930, width: 100, height: 50)
        )
        XCTAssertEqual(
            appKitFrame(fromAX: CGRect(x: 0, y: 0, width: 1000, height: 1000), primaryHeight: 1000),
            CGRect(x: 0, y: 0, width: 1000, height: 1000)
        )
        XCTAssertEqual(
            appKitFrame(fromAX: CGRect(x: 4, y: 6, width: 8, height: 8), primaryHeight: 8).origin.y,
            -6
        )

        let fractional = CGRect(x: 10.4, y: 20.6, width: 100.4, height: 50.6)
        XCTAssertEqual(
            roundRect(appKitFrame(fromAX: fractional, primaryHeight: 1000)),
            CGRect(x: 10, y: 929, width: 100, height: 51)
        )
        XCTAssertEqual(roundRect(CGRect(x: 1.5, y: -1.5, width: 2.5, height: 0.5)), CGRect(x: 2, y: -2, width: 3, height: 1))
        XCTAssertEqual(roundRect(CGRect(x: 1.4, y: 1.6, width: 2.4, height: 2.5)), CGRect(x: 1, y: 2, width: 2, height: 3))

        let sameA = roundRect(appKitFrame(fromAX: CGRect(x: 10.1, y: 20.1, width: 100.1, height: 50.1), primaryHeight: 1000))
        let sameB = roundRect(appKitFrame(fromAX: CGRect(x: 10.4, y: 20.4, width: 99.6, height: 49.6), primaryHeight: 1000))
        XCTAssertEqual(sameA, sameB)
        let crossed = roundRect(appKitFrame(fromAX: CGRect(x: 10.6, y: 20.1, width: 100.1, height: 50.1), primaryHeight: 1000))
        XCTAssertNotEqual(sameA, crossed)
    }

    func testCoveredDisplayNeedsMoreThanNinetyPercentAndKeepsTheFirstMatch() {
        let main = ScreenBox(frame: CGRect(x: 0, y: 0, width: 10000, height: 10000), displayID: 1)
        let side = ScreenBox(frame: CGRect(x: 10000, y: 0, width: 10000, height: 10000), displayID: 2)
        XCTAssertNil(coveredDisplayID(frame: nil, screens: [main]))
        XCTAssertNil(coveredDisplayID(frame: main.frame, screens: []))
        XCTAssertNil(coveredDisplayID(frame: .null, screens: [main]))
        XCTAssertEqual(coveredDisplayID(frame: main.frame, screens: [main, side]), 1)
        XCTAssertEqual(
            coveredDisplayID(frame: CGRect(x: 10000, y: 0, width: 10000, height: 10000), screens: [main, side]),
            2
        )
        XCTAssertNil(
            coveredDisplayID(frame: CGRect(x: 0, y: 0, width: 10000, height: 5000), screens: [main])
        )
        XCTAssertNil(
            coveredDisplayID(frame: CGRect(x: 0, y: 0, width: 10000, height: 8999), screens: [main])
        )
        XCTAssertNil(
            coveredDisplayID(frame: CGRect(x: 0, y: 0, width: 10000, height: 9000), screens: [main])
        )
        XCTAssertEqual(
            coveredDisplayID(frame: CGRect(x: 0, y: 0, width: 10000, height: 9001), screens: [main]),
            1
        )
        XCTAssertNil(
            coveredDisplayID(frame: CGRect(x: 5000, y: 0, width: 10000, height: 10000), screens: [main, side])
        )
        XCTAssertEqual(
            coveredDisplayID(frame: CGRect(x: 500, y: 0, width: 10000, height: 10000), screens: [main, side]),
            1
        )
        XCTAssertNil(
            coveredDisplayID(frame: CGRect(x: 10000, y: 0, width: 50, height: 50), screens: [main])
        )
        let zeroID = ScreenBox(frame: main.frame, displayID: 0)
        XCTAssertEqual(coveredDisplayID(frame: main.frame, screens: [zeroID]), 0)
        XCTAssertEqual(
            coveredDisplayID(frame: main.frame, screens: [
                ScreenBox(frame: main.frame, displayID: 4),
                ScreenBox(frame: main.frame, displayID: 9),
            ]),
            4
        )
    }

    func testFocusPollForcesAReadEveryFourthTick() {
        for tick in [0, 4, 8, 12, -4] {
            XCTAssertTrue(focusPollForcesRefresh(tick), "tick \(tick)")
        }
        for tick in [1, 2, 3, 5, 7, -1] {
            XCTAssertFalse(focusPollForcesRefresh(tick), "tick \(tick)")
        }
    }

    func testShadeAlphaFadeAndCoveredDisplay() {
        XCTAssertEqual(shadeAlpha(percent: 0), 0)
        XCTAssertEqual(shadeAlpha(percent: 50), 0.5)
        XCTAssertEqual(shadeAlpha(percent: 100), 1)
        XCTAssertEqual(shadeAlpha(percent: 10), CGFloat(10) / 100)
        XCTAssertEqual(shadeAlpha(percent: -10), CGFloat(-10) / 100)
        XCTAssertEqual(shadeAlpha(percent: 200), 2)

        XCTAssertTrue(shadeFadeRequested(animated: true, effectOn: false))
        XCTAssertFalse(shadeFadeRequested(animated: true, effectOn: true))
        XCTAssertFalse(shadeFadeRequested(animated: false, effectOn: false))
        XCTAssertFalse(shadeFadeRequested(animated: false, effectOn: true))

        let fadeIns: [(Bool, CGFloat, Bool, Bool)] = [
            (false, 0, false, false),
            (true, 0, false, true),
            (true, 0.009, false, true),
            (true, 0.01, false, false),
            (true, 0.02, false, false),
            (true, 0, true, false),
        ]
        for (requested, alpha, reduce, expected) in fadeIns {
            XCTAssertEqual(
                shouldFadeShadeIn(fadeIn: requested, alpha: alpha, reduceMotion: reduce),
                expected,
                "in \(requested) \(alpha) \(reduce)"
            )
        }

        XCTAssertTrue(shouldFadeShadeOut(animated: true, effectOn: true, reduceMotion: false, isVisible: true, alpha: 0.02))
        XCTAssertFalse(shouldFadeShadeOut(animated: true, effectOn: true, reduceMotion: false, isVisible: true, alpha: 0.01))
        XCTAssertTrue(shouldFadeShadeOut(animated: true, effectOn: true, reduceMotion: false, isVisible: true, alpha: 0.0100001))
        XCTAssertFalse(shouldFadeShadeOut(animated: true, effectOn: true, reduceMotion: false, isVisible: false, alpha: 0.02))
        XCTAssertFalse(shouldFadeShadeOut(animated: false, effectOn: true, reduceMotion: false, isVisible: true, alpha: 0.02))
        XCTAssertFalse(shouldFadeShadeOut(animated: true, effectOn: false, reduceMotion: false, isVisible: true, alpha: 0.02))
        XCTAssertFalse(shouldFadeShadeOut(animated: true, effectOn: true, reduceMotion: true, isVisible: true, alpha: 0.02))

        XCTAssertEqual(behindShade(displayID: 1, covered: 1, windowID: 9), .clear)
        XCTAssertEqual(behindShade(displayID: 1, covered: 2, windowID: 9), .below(9))
        XCTAssertEqual(behindShade(displayID: 1, covered: nil, windowID: 9), .below(9))
        XCTAssertEqual(behindShade(displayID: 0, covered: 0, windowID: 4), .clear)
        XCTAssertEqual(behindShade(displayID: 0, covered: nil, windowID: 4), .below(4))
    }

    func testScreenSyncDropsMissingDisplaysAndResizesOnlyAChangedFrame() {
        XCTAssertFalse(isUsableDisplay(0))
        XCTAssertTrue(isUsableDisplay(1))
        XCTAssertTrue(isUsableDisplay(.max))
        XCTAssertEqual(
            shadeDisplaysToRemove(existing: [1, 2], current: [2, 3]),
            [1]
        )
        XCTAssertTrue(shadeDisplaysToRemove(existing: [], current: [1]).isEmpty)
        XCTAssertEqual(shadeDisplaysToRemove(existing: [1, 2], current: []), [1, 2])
        XCTAssertTrue(shadeDisplaysToRemove(existing: [1], current: [1]).isEmpty)

        let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        let moved = CGRect(x: 0, y: 0, width: 120, height: 100)
        XCTAssertEqual(shadeScreenAction(existing: .absent, screenFrame: frame), .create)
        XCTAssertEqual(shadeScreenAction(existing: .frame(frame), screenFrame: frame), .keep)
        XCTAssertEqual(shadeScreenAction(existing: .frame(frame), screenFrame: moved), .resize(moved))
        XCTAssertEqual(
            shadeScreenAction(existing: .frame(.zero), screenFrame: CGRect(x: 1, y: 0, width: 0, height: 0)),
            .resize(CGRect(x: 1, y: 0, width: 0, height: 0))
        )
    }

    func testShadeWindowStartsInvisibleAndCannotTakeFocus() {
        guard let screen = NSScreen.screens.first(where: { isUsableDisplay($0.displayID) }) else { return }
        let window = ShadeWindow(screen: screen)
        defer { window.close() }
        XCTAssertFalse(window.isVisible)
        XCTAssertFalse(window.canBecomeKey)
        XCTAssertFalse(window.canBecomeMain)
        XCTAssertEqual(window.displayID, screen.displayID)
        XCTAssertEqual(window.alphaValue, 0)
        XCTAssertTrue(window.ignoresMouseEvents)
        XCTAssertFalse(window.isOpaque)
        XCTAssertEqual(window.frame, screen.frame)
    }
}
