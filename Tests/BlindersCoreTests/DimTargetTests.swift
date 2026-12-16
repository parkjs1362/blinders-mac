import XCTest
@testable import BlindersCore

final class DimTargetTests: XCTestCase {
    func testARealWindowStaysBrightIncludingFinder() {
        XCTAssertEqual(dimTarget(bundleID: "com.apple.Safari", windowID: 5), .behind(5))
        XCTAssertEqual(dimTarget(bundleID: "com.apple.finder", windowID: 7), .behind(7))
        XCTAssertEqual(dimTarget(bundleID: nil, windowID: 9), .behind(9))
        XCTAssertEqual(dimTarget(bundleID: "", windowID: 1), .behind(1))
        XCTAssertEqual(dimTarget(bundleID: "com.apple.finder", windowID: UInt32.max), .behind(UInt32.max))
    }

    func testMissingWindowCoversEverythingExceptFinder() {
        XCTAssertEqual(dimTarget(bundleID: "com.apple.finder", windowID: nil), .hidden)
        XCTAssertEqual(dimTarget(bundleID: "com.apple.finder", windowID: 0), .hidden)
        XCTAssertEqual(dimTarget(bundleID: "com.google.Chrome", windowID: nil), .coverAll)
        XCTAssertEqual(dimTarget(bundleID: "com.google.Chrome", windowID: 0), .coverAll)
        XCTAssertEqual(dimTarget(bundleID: nil, windowID: nil), .coverAll)
        XCTAssertEqual(dimTarget(bundleID: nil, windowID: 0), .coverAll)
        XCTAssertEqual(dimTarget(bundleID: "", windowID: nil), .coverAll)
        XCTAssertEqual(dimTarget(bundleID: "com.apple.Finder", windowID: nil), .coverAll)
        XCTAssertEqual(dimTarget(bundleID: "com.apple.finders", windowID: nil), .coverAll)
    }

    func testDimTargetDescriptions() {
        XCTAssertEqual(DimTarget.behind(5).description, "behind(5)")
        XCTAssertEqual(DimTarget.behind(0).description, "behind(0)")
        XCTAssertEqual(DimTarget.coverAll.description, "coverAll")
        XCTAssertEqual(DimTarget.hidden.description, "hidden")
    }

    func testBuiltInSelfCheckKeepsTheLaunchCases() {
        let expected = [
            DimTargetCheck(bundleID: "com.apple.Safari", windowID: 5, expected: .behind(5)),
            DimTargetCheck(bundleID: "com.apple.finder", windowID: nil, expected: .hidden),
            DimTargetCheck(bundleID: "com.apple.finder", windowID: 0, expected: .hidden),
            DimTargetCheck(bundleID: "com.google.Chrome", windowID: nil, expected: .coverAll),
            DimTargetCheck(bundleID: nil, windowID: nil, expected: .coverAll),
        ]
        XCTAssertEqual(dimTargetSelfCheckCases, expected)
        for item in dimTargetSelfCheckCases {
            XCTAssertEqual(dimTarget(bundleID: item.bundleID, windowID: item.windowID), item.expected)
        }
        XCTAssertTrue(runDimTargetSelfCheck())
    }

    func testSelfCheckFailsWhenACaseDoesNotMatch() {
        let broken = [DimTargetCheck(bundleID: "com.apple.finder", windowID: 5, expected: .hidden)]
        XCTAssertFalse(runDimTargetSelfCheck(cases: broken))
        XCTAssertTrue(runDimTargetSelfCheck(cases: []))
    }

    func testWindowIDZeroOrAFailedCopyIsDropped() {
        XCTAssertNil(resolvedWindowID(copySucceeded: false, rawID: 5))
        XCTAssertNil(resolvedWindowID(copySucceeded: false, rawID: 0))
        XCTAssertNil(resolvedWindowID(copySucceeded: true, rawID: 0))
        XCTAssertEqual(resolvedWindowID(copySucceeded: true, rawID: 1), 1)
        XCTAssertEqual(resolvedWindowID(copySucceeded: true, rawID: UInt32.max), UInt32.max)
    }
}
