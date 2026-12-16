import XCTest
@testable import BlindersCore

final class FrontTests: XCTestCase {
    func testFrontInfoPublishesOnForceOrAnyChange() {
        let same = FrontInfo(bundleID: "com.apple.Safari", windowID: 4, frame: BlindersRect(x: 1, y: 2, width: 3, height: 4))
        XCTAssertFalse(shouldPublishFront(force: false, next: same, last: same))
        XCTAssertTrue(shouldPublishFront(force: true, next: same, last: same))

        var changed = same
        changed.bundleID = "com.apple.finder"
        XCTAssertTrue(shouldPublishFront(force: false, next: changed, last: same))

        changed = same
        changed.windowID = 5
        XCTAssertTrue(shouldPublishFront(force: false, next: changed, last: same))

        changed = same
        changed.frame = BlindersRect(x: 1, y: 2, width: 3, height: 5)
        XCTAssertTrue(shouldPublishFront(force: false, next: changed, last: same))

        let empty = FrontInfo(bundleID: nil, windowID: nil, frame: nil)
        XCTAssertFalse(shouldPublishFront(force: false, next: empty, last: empty))
        XCTAssertTrue(shouldPublishFront(force: false, next: same, last: empty))
    }

    func testPollForcesEveryFourthTick() {
        var scheduler = PollScheduler()
        var forces: [Bool] = []
        for _ in 0..<8 {
            forces.append(scheduler.poll())
        }
        XCTAssertEqual(forces, [false, false, false, true, false, false, false, true])
        XCTAssertEqual(scheduler.ticks, 8)
    }
}
