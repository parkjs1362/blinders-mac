import XCTest
@testable import BlindersCore

final class GeometryTests: XCTestCase {
    func testIntersectionDropsEmptyAndTouchingRects() {
        let screen = BlindersRect(x: 0, y: 0, width: 100, height: 80)
        XCTAssertNil(screen.intersection(BlindersRect(x: 100, y: 0, width: 10, height: 80)))
        XCTAssertNil(screen.intersection(BlindersRect(x: 200, y: 200, width: 10, height: 10)))
        XCTAssertEqual(
            screen.intersection(BlindersRect(x: 90, y: 10, width: 20, height: 30)),
            BlindersRect(x: 90, y: 10, width: 10, height: 30)
        )
        XCTAssertEqual(
            screen.intersection(BlindersRect(x: -10, y: -10, width: 200, height: 200)),
            screen
        )
        XCTAssertEqual(
            BlindersRect(x: 0, y: -100, width: 40, height: 20)
                .intersection(BlindersRect(x: 10, y: -90, width: 10, height: 5)),
            BlindersRect(x: 10, y: -90, width: 10, height: 5)
        )
    }

    func testCoveredDisplayUsesStrictlyMoreThanNinetyPercent() {
        let screen = display(4, x: 0, y: 0, width: 1000, height: 1000)
        XCTAssertNil(coveredDisplay(frame: nil, screens: [screen]))
        XCTAssertNil(coveredDisplay(frame: screen.frame, screens: []))
        XCTAssertEqual(coveredDisplay(frame: screen.frame, screens: [screen]), 4)
        XCTAssertNil(coveredDisplay(frame: rect(0, 0, 900, 1000), screens: [screen]))
        XCTAssertNil(coveredDisplay(frame: rect(0, 0, 899, 1000), screens: [screen]))
        XCTAssertEqual(coveredDisplay(frame: rect(0, 0, 901, 1000), screens: [screen]), 4)
        XCTAssertNil(coveredDisplay(frame: rect(0, 0, 500, 1000), screens: [screen]))
        XCTAssertEqual(coveredDisplay(frame: rect(-10, -10, 1200, 1200), screens: [screen]), 4)
        XCTAssertNil(coveredDisplay(frame: rect(999, 0, 100, 1000), screens: [screen]))
    }

    func testTheFirstCoveredDisplayWins() {
        let left = display(11, x: 0, y: 0, width: 1000, height: 1000)
        let right = display(22, x: 1000, y: 0, width: 1000, height: 1000)
        let both = rect(0, 0, 2000, 1000)
        XCTAssertEqual(coveredDisplay(frame: both, screens: [left, right]), 11)
        XCTAssertEqual(coveredDisplay(frame: right.frame, screens: [left, right]), 22)
    }

    func testADisplayIDOfZeroIsARealResult() {
        let screen = display(0, x: 0, y: 0, width: 10, height: 10)
        XCTAssertEqual(coveredDisplay(frame: screen.frame, screens: [screen]), 0)
    }

    func testNegativeScreenSizeDoesNotCountAsCovered() {
        let flipped = display(3, x: 100, y: 0, width: -100, height: 100)
        XCTAssertNil(coveredDisplay(frame: rect(0, 0, 100, 100), screens: [flipped]))
        let empty = display(7, x: 0, y: 0, width: 0, height: 100)
        XCTAssertNil(coveredDisplay(frame: rect(0, 0, 50, 50), screens: [empty]))
    }

    func testNegativeDisplayOriginCanBeTheCoveredScreen() {
        let main = display(1, x: 0, y: 0, width: 1000, height: 1000)
        let below = display(2, x: 0, y: -1000, width: 1000, height: 1000)
        XCTAssertEqual(coveredDisplay(frame: below.frame, screens: [main, below]), 2)
    }

    func testWindowFrameFlipsFromAccessibilityCoordinates() {
        let primary = [ScreenOrigin(x: 0, y: 0, height: 1000)]
        XCTAssertEqual(
            convertedWindowFrame(axX: 10, axY: 20, axWidth: 100, axHeight: 50, screens: primary),
            BlindersRect(x: 10, y: 930, width: 100, height: 50)
        )
    }

    func testWindowFrameUsesTheZeroOriginScreenEvenWhenItIsNotFirst() {
        let screens = [
            ScreenOrigin(x: 10, y: 0, height: 500),
            ScreenOrigin(x: 0, y: 0, height: 800),
        ]
        XCTAssertEqual(
            convertedWindowFrame(axX: 0, axY: 0, axWidth: 10, axHeight: 10, screens: screens),
            BlindersRect(x: 0, y: 790, width: 10, height: 10)
        )
    }

    func testWindowFrameFallsBackWhenNoScreenSitsAtTheOrigin() {
        let offset = [ScreenOrigin(x: 0, y: 5, height: 700)]
        XCTAssertEqual(
            convertedWindowFrame(axX: 0, axY: 0, axWidth: 10, axHeight: 10, screens: offset),
            BlindersRect(x: 0, y: 690, width: 10, height: 10)
        )
        XCTAssertEqual(
            convertedWindowFrame(axX: 5, axY: 10, axWidth: 30, axHeight: 20, screens: []),
            BlindersRect(x: 5, y: -10, width: 30, height: 20)
        )
    }

    func testWindowFrameRejectsTinySizesBeforeRounding() {
        let screens = [ScreenOrigin(x: 0, y: 0, height: 1000)]
        XCTAssertNil(convertedWindowFrame(axX: 0, axY: 0, axWidth: 1.6, axHeight: 10, screens: screens))
        XCTAssertNil(convertedWindowFrame(axX: 0, axY: 0, axWidth: 10, axHeight: 1.999, screens: screens))
        XCTAssertNil(convertedWindowFrame(axX: 0, axY: 0, axWidth: -5, axHeight: 10, screens: screens))
        XCTAssertEqual(
            convertedWindowFrame(axX: 0, axY: 0, axWidth: 2, axHeight: 2, screens: screens),
            BlindersRect(x: 0, y: 998, width: 2, height: 2)
        )
    }

    func testWindowFrameRoundsHalfAwayFromZero() {
        let screens = [ScreenOrigin(x: 0, y: 0, height: 100)]
        XCTAssertEqual(
            convertedWindowFrame(axX: 1.5, axY: 0, axWidth: 2.5, axHeight: 2.5, screens: screens),
            BlindersRect(x: 2, y: 98, width: 3, height: 3)
        )
        let short = [ScreenOrigin(x: 0, y: 0, height: 10)]
        XCTAssertEqual(
            convertedWindowFrame(axX: -1.5, axY: 9, axWidth: 2.5, axHeight: 2.5, screens: short),
            BlindersRect(x: -2, y: -2, width: 3, height: 3)
        )
    }
}

private func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> BlindersRect {
    BlindersRect(x: x, y: y, width: width, height: height)
}

private func display(_ id: UInt32, x: Double, y: Double, width: Double, height: Double) -> DisplayBounds {
    DisplayBounds(id: id, frame: rect(x, y, width, height))
}
