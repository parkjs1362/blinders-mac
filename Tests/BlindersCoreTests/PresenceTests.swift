import XCTest
@testable import BlindersCore

final class PresenceTests: XCTestCase {
    func testMissingPresenceDefaultsToBothVisibleWithoutStoring() {
        let missing = PresenceState(storedMenuBar: nil, storedDock: nil)
        XCTAssertTrue(missing.menuBar)
        XCTAssertTrue(missing.dock)
        XCTAssertFalse(missing.shouldStoreRepair)

        let menuOnly = PresenceState(storedMenuBar: false, storedDock: nil)
        XCTAssertFalse(menuOnly.menuBar)
        XCTAssertTrue(menuOnly.dock)
        XCTAssertFalse(menuOnly.shouldStoreRepair)

        let dockOnly = PresenceState(storedMenuBar: nil, storedDock: false)
        XCTAssertTrue(dockOnly.menuBar)
        XCTAssertFalse(dockOnly.dock)
        XCTAssertFalse(dockOnly.shouldStoreRepair)

        let stored = PresenceState(storedMenuBar: false, storedDock: true)
        XCTAssertFalse(stored.menuBar)
        XCTAssertTrue(stored.dock)
        XCTAssertFalse(stored.shouldStoreRepair)
    }

    func testBothHiddenRepairsToBothVisibleAndAsksToStore() {
        let repaired = PresenceState(storedMenuBar: false, storedDock: false)
        XCTAssertTrue(repaired.menuBar)
        XCTAssertTrue(repaired.dock)
        XCTAssertTrue(repaired.shouldStoreRepair)
    }

    func testTurningTheLastPresenceOffIsRejected() {
        XCTAssertEqual(
            updateMenuBar(turningOn: false, menuBar: true, dock: false),
            .rejected
        )
        XCTAssertEqual(
            updateDock(turningOn: false, menuBar: false, dock: true),
            .rejected
        )
        XCTAssertEqual(
            updateMenuBar(turningOn: false, menuBar: false, dock: false),
            .rejected
        )
    }

    func testPresenceCanTurnOffWhenTheOtherStaysOn() {
        XCTAssertEqual(
            updateMenuBar(turningOn: false, menuBar: true, dock: true),
            .applied(menuBar: false, dock: true)
        )
        XCTAssertEqual(
            updateDock(turningOn: false, menuBar: true, dock: true),
            .applied(menuBar: true, dock: false)
        )
        XCTAssertEqual(
            updateMenuBar(turningOn: true, menuBar: false, dock: false),
            .applied(menuBar: true, dock: false)
        )
        XCTAssertEqual(
            updateDock(turningOn: true, menuBar: false, dock: false),
            .applied(menuBar: false, dock: true)
        )
    }

    func testAnotherProcessIDMeansASecondInstance() {
        XCTAssertFalse(hasOtherInstance(processIDs: [], current: 10))
        XCTAssertFalse(hasOtherInstance(processIDs: [10], current: 10))
        XCTAssertFalse(hasOtherInstance(processIDs: [10, 10], current: 10))
        XCTAssertTrue(hasOtherInstance(processIDs: [11], current: 10))
        XCTAssertTrue(hasOtherInstance(processIDs: [10, 11], current: 10))
        XCTAssertTrue(hasOtherInstance(processIDs: [11, 12], current: 10))
    }
}
