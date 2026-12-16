import XCTest
@testable import Blinders

final class DimTargetTests: XCTestCase {
    func testDimTargetPicksTheFrontWindowBeforeTheFinderShortcut() {
        let cases: [(String?, CGWindowID?, DimTarget)] = [
            ("com.apple.Safari", 5, .behind(5)),
            ("com.apple.finder", nil, .hidden),
            ("com.apple.finder", 0, .hidden),
            ("com.apple.finder", 1, .behind(1)),
            ("com.google.Chrome", nil, .coverAll),
            ("com.google.Chrome", 0, .coverAll),
            (nil, nil, .coverAll),
            (nil, 0, .coverAll),
            (nil, 9, .behind(9)),
            ("", nil, .coverAll),
            ("COM.APPLE.FINDER", nil, .coverAll),
            ("com.apple.finder.extras", nil, .coverAll),
            ("com.apple.Safari", .max, .behind(.max)),
        ]
        for (bundle, window, expected) in cases {
            XCTAssertEqual(
                dimTarget(bundleID: bundle, windowID: window),
                expected,
                "\(bundle ?? "nil") \(String(describing: window))"
            )
        }
        XCTAssertTrue(runDimTargetSelfCheck())
    }

    func testDimTargetDescriptionAndEquality() {
        XCTAssertEqual(DimTarget.behind(5).description, "behind(5)")
        XCTAssertEqual(DimTarget.behind(0).description, "behind(0)")
        XCTAssertEqual(DimTarget.coverAll.description, "coverAll")
        XCTAssertEqual(DimTarget.hidden.description, "hidden")
        XCTAssertEqual(DimTarget.behind(1), .behind(1))
        XCTAssertNotEqual(DimTarget.behind(1), .behind(2))
        XCTAssertNotEqual(DimTarget.coverAll, .hidden)
        XCTAssertNotEqual(DimTarget.hidden, .behind(1))
    }

    func testFrontInfoEqualityTracksTheFieldsTheMonitorCompares() {
        let empty = FrontInfo(bundleID: nil, windowID: nil, frame: nil)
        XCTAssertEqual(empty, FrontInfo(bundleID: nil, windowID: nil, frame: nil))
        XCTAssertNotEqual(empty, FrontInfo(bundleID: "com.apple.Safari", windowID: nil, frame: nil))
        let frame = CGRect(x: 1, y: 2, width: 3, height: 4)
        let full = FrontInfo(bundleID: "com.apple.Safari", windowID: 7, frame: frame)
        XCTAssertEqual(full, FrontInfo(bundleID: "com.apple.Safari", windowID: 7, frame: frame))
        XCTAssertNotEqual(full, FrontInfo(bundleID: "com.apple.Safari", windowID: 8, frame: frame))
        XCTAssertNotEqual(full, FrontInfo(bundleID: "com.apple.Safari", windowID: 7, frame: frame.offsetBy(dx: 1, dy: 0)))
    }
}
