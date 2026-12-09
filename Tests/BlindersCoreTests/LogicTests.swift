import CoreGraphics
import XCTest
@testable import BlindersCore

final class LogicTests: XCTestCase {
    func testLanguageAndCopy() {
        XCTAssertEqual(languageCode(preferred: nil), "en")
        XCTAssertEqual(languageCode(preferred: ""), "en")
        XCTAssertEqual(languageCode(preferred: "en-GB"), "en")
        XCTAssertEqual(languageCode(preferred: "ko-KR"), "ko")
        XCTAssertEqual(languageCode(preferred: "JA"), "ja")
        XCTAssertEqual(languageCode(preferred: "zh-Hant-HK"), "zh")
        XCTAssertEqual(languageCode(preferred: "es-MX"), "es")
        XCTAssertEqual(languageCode(preferred: "de-DE"), "de")
        XCTAssertEqual(languageCode(preferred: "fr-CA"), "fr")
        XCTAssertEqual(languageCode(preferred: "pt-BR"), "en")
        XCTAssertEqual(copyString(code: "ko", strings: ["ko": "가", "en": "A"]), "가")
        XCTAssertEqual(copyString(code: "ja", strings: ["en": "A"]), "A")
        XCTAssertEqual(copyString(code: "ja", strings: ["ko": "가"]), "")
        XCTAssertEqual(copyString(code: "en", strings: [:]), "")
    }

    func testNonemptyMessage() {
        XCTAssertEqual(nonemptyMessage("  failed  "), "failed")
        XCTAssertNil(nonemptyMessage(" "))
        XCTAssertNil(nonemptyMessage("\n"))
    }

    func testDimTarget() {
        XCTAssertTrue(runDimTargetSelfCheck())
        XCTAssertEqual(dimTarget(bundleID: "com.apple.finder", windowID: 12), .behind(12))
        XCTAssertEqual(dimTarget(bundleID: nil, windowID: nil), .coverAll)
        XCTAssertEqual(dimTarget(bundleID: "com.apple.finder", windowID: 0), .hidden)
        XCTAssertEqual(DimTarget.behind(3).description, "behind(3)")
        XCTAssertEqual(DimTarget.coverAll.description, "coverAll")
        XCTAssertEqual(DimTarget.hidden.description, "hidden")
    }

    func testPreferencesAndPercents() {
        XCTAssertEqual(intPreference(nil), .missing)
        XCTAssertEqual(intPreference(50), .value(50))
        XCTAssertEqual(intPreference("50"), .invalid)
        XCTAssertEqual(boolPreference(nil), .missing)
        XCTAssertEqual(boolPreference(true), .value(true))
        XCTAssertEqual(boolPreference(false), .value(false))
        XCTAssertEqual(boolPreference(1), .invalid)
        XCTAssertEqual(intPreference(true), .invalid)
        XCTAssertEqual(intPreference(NSNumber(value: 50)), .value(50))
        XCTAssertEqual(intPreference(NSNumber(value: 0)), .value(0))
        XCTAssertEqual(boolPreference(NSNumber(value: true)), .value(true))
        XCTAssertEqual(boolPreference(NSNumber(value: false)), .value(false))
        XCTAssertEqual(normalizePercent(Int.min).value, 0)
        XCTAssertEqual(normalizeSavedPercent(Int.min, percent: 40).value, 10)

        XCTAssertEqual(normalizePercent(nil).value, 50)
        XCTAssertFalse(normalizePercent(nil).adjusted)
        XCTAssertEqual(normalizePercent(50).value, 50)
        XCTAssertFalse(normalizePercent(50).adjusted)
        XCTAssertEqual(normalizePercent(0).value, 0)
        XCTAssertEqual(normalizePercent(100).value, 100)
        XCTAssertFalse(normalizePercent(100).adjusted)
        XCTAssertEqual(normalizePercent(95).value, 90)
        XCTAssertTrue(normalizePercent(95).adjusted)
        XCTAssertEqual(normalizePercent(9).value, 0)
        XCTAssertEqual(normalizePercent(-15).value, 0)
        XCTAssertEqual(normalizePercent(1000).value, 100)
        XCTAssertEqual(normalizePercent(Int.max).value, 100)

        XCTAssertEqual(normalizeSavedPercent(nil, percent: 0).value, 10)
        XCTAssertFalse(normalizeSavedPercent(nil, percent: 0).adjusted)
        XCTAssertEqual(normalizeSavedPercent(nil, percent: 55).value, 50)
        XCTAssertEqual(normalizeSavedPercent(nil, percent: 100).value, 100)
        XCTAssertEqual(normalizeSavedPercent(30, percent: 80).value, 30)
        XCTAssertFalse(normalizeSavedPercent(30, percent: 80).adjusted)
        XCTAssertEqual(normalizeSavedPercent(31, percent: 80).value, 30)
        XCTAssertTrue(normalizeSavedPercent(31, percent: 80).adjusted)
        XCTAssertEqual(normalizeSavedPercent(0, percent: 50).value, 10)
        XCTAssertEqual(normalizeSavedPercent(110, percent: 50).value, 100)
        XCTAssertEqual(normalizeSavedPercent(-15, percent: 50).value, 10)
    }

    func testPresence() {
        XCTAssertEqual(resolvePresence(menuBar: nil, dock: nil), Presence(menuBar: true, dock: true, repairedBothOff: false))
        XCTAssertEqual(resolvePresence(menuBar: true, dock: false), Presence(menuBar: true, dock: false, repairedBothOff: false))
        XCTAssertEqual(resolvePresence(menuBar: false, dock: true), Presence(menuBar: false, dock: true, repairedBothOff: false))
        XCTAssertEqual(resolvePresence(menuBar: false, dock: false), Presence(menuBar: true, dock: true, repairedBothOff: true))
    }

    func testShadePauseAndPage() {
        XCTAssertEqual(shadeAlpha(percent: 0), 0)
        XCTAssertEqual(shadeAlpha(percent: 50), 0.5)
        XCTAssertEqual(shadeAlpha(percent: 100), 1)
        XCTAssertEqual(shadeAlpha(percent: -10), 0)
        XCTAssertEqual(shadeAlpha(percent: 150), 1)

        let now = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertNil(pauseDeadline(minutes: 0, now: now))
        XCTAssertNil(pauseDeadline(minutes: -5, now: now))
        XCTAssertEqual(pauseDeadline(minutes: 10, now: now), now.addingTimeInterval(600))
        XCTAssertFalse(pauseIsActive(until: nil, now: now))
        XCTAssertFalse(pauseIsActive(until: now, now: now))
        XCTAssertFalse(pauseIsActive(until: now.addingTimeInterval(-1), now: now))
        XCTAssertTrue(pauseIsActive(until: now.addingTimeInterval(1), now: now))
        XCTAssertEqual(remainingPauseMinutes(until: now.addingTimeInterval(60), now: now), 1)
        XCTAssertEqual(remainingPauseMinutes(until: now.addingTimeInterval(61), now: now), 2)
        XCTAssertEqual(remainingPauseMinutes(until: now.addingTimeInterval(1), now: now), 1)
        XCTAssertEqual(remainingPauseMinutes(until: now.addingTimeInterval(-30), now: now), 1)
        XCTAssertEqual(
            remainingPauseMinutes(
                until: Date(timeIntervalSinceReferenceDate: 1e21),
                now: Date(timeIntervalSinceReferenceDate: 0)
            ),
            Int.max
        )
        XCTAssertEqual(
            remainingPauseMinutes(
                until: Date(timeIntervalSinceReferenceDate: .infinity),
                now: Date(timeIntervalSinceReferenceDate: 0)
            ),
            Int.max
        )

        XCTAssertEqual(pageIndex(0, count: 3), 0)
        XCTAssertEqual(pageIndex(2, count: 3), 2)
        XCTAssertNil(pageIndex(-1, count: 3))
        XCTAssertNil(pageIndex(3, count: 3))
        XCTAssertNil(pageIndex(0, count: 0))
    }

    func testHotkeyAndAXReports() {
        XCTAssertEqual(hotkeyStatus(install: 0, register: 0), 0)
        XCTAssertEqual(hotkeyStatus(install: 5, register: 0), 5)
        XCTAssertEqual(hotkeyStatus(install: 0, register: -50), -50)

        XCTAssertNil(axAttributeReport(code: AXCodes.success))
        XCTAssertEqual(axAttributeReport(code: AXCodes.noValue), .empty)
        XCTAssertEqual(axAttributeReport(code: AXCodes.cannotComplete), .empty)
        XCTAssertEqual(axAttributeReport(code: AXCodes.apiDisabled), .error(code: AXCodes.apiDisabled))
        XCTAssertEqual(axAttributeReport(code: AXCodes.failure), .error(code: AXCodes.failure))
        XCTAssertEqual(acceptedWindowID(status: AXCodes.success, windowID: 7), 7)
        XCTAssertNil(acceptedWindowID(status: AXCodes.success, windowID: 0))
        XCTAssertNil(acceptedWindowID(status: AXCodes.failure, windowID: 7))
        XCTAssertNil(acceptedWindowID(status: AXCodes.noValue, windowID: 7))
    }

    func testFramesAndCoveredDisplay() {
        XCTAssertFalse(isUsableFrame(.null))
        XCTAssertFalse(isUsableFrame(CGRect(x: 0, y: 0, width: 0, height: 10)))
        XCTAssertFalse(isUsableFrame(CGRect(x: CGFloat.nan, y: 0, width: 10, height: 10)))
        XCTAssertFalse(isAcceptedWindowFrame(CGRect(x: 0, y: 0, width: 1, height: 10)))
        XCTAssertTrue(isAcceptedWindowFrame(CGRect(x: 0, y: 0, width: 2, height: 2)))
        XCTAssertFalse(isAcceptedWindowFrame(CGRect(x: 0, y: 0, width: CGFloat.infinity, height: 10)))

        let screen = DisplayBounds(id: 1, frame: CGRect(x: 0, y: 0, width: 1000, height: 1000))
        XCTAssertNil(coveredDisplayID(frame: nil, displays: [screen]))
        XCTAssertNil(coveredDisplayID(frame: CGRect(x: 0, y: 0, width: 1000, height: 500), displays: [screen]))
        XCTAssertEqual(
            coveredDisplayID(frame: CGRect(x: 0, y: 0, width: 1000, height: 960), displays: [screen]),
            1
        )
        XCTAssertEqual(
            coveredDisplayID(frame: CGRect(x: -20, y: -20, width: 2000, height: 2000), displays: [screen]),
            1
        )
        XCTAssertNil(coveredDisplayID(frame: CGRect(x: CGFloat.infinity, y: 0, width: 1000, height: 1000), displays: [screen]))
        XCTAssertNil(coveredDisplayID(frame: screen.frame, displays: []))

        let huge = CGRect(
            x: 0, y: 0,
            width: CGFloat.greatestFiniteMagnitude,
            height: CGFloat.greatestFiniteMagnitude
        )
        XCTAssertNil(coveredDisplayID(frame: huge, displays: [DisplayBounds(id: 3, frame: huge)]))
        let broken = DisplayBounds(id: 9, frame: CGRect(x: 0, y: 0, width: 0, height: 1000))
        XCTAssertNil(coveredDisplayID(frame: CGRect(x: 0, y: 0, width: 10, height: 10), displays: [broken]))

        let other = DisplayBounds(id: 2, frame: CGRect(x: 2000, y: 0, width: 100, height: 100))
        XCTAssertEqual(
            coveredDisplayID(frame: CGRect(x: 2000, y: 0, width: 100, height: 100), displays: [screen, other]),
            2
        )
        let duplicate = DisplayBounds(id: 4, frame: screen.frame)
        XCTAssertEqual(
            coveredDisplayID(frame: screen.frame, displays: [screen, duplicate]),
            1
        )
    }

    func testIssueLog() {
        let log = IssueLog()
        XCTAssertNil(log.record(nil))
        XCTAssertEqual(log.record("focused window empty"), "focused window empty")
        XCTAssertNil(log.record("focused window empty"))
        XCTAssertEqual(log.record("focused window failed (-25211)"), "focused window failed (-25211)")
        XCTAssertNil(log.record(nil))
        XCTAssertEqual(log.record("focused window failed (-25211)"), "focused window failed (-25211)")
    }
}
