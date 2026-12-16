import XCTest
@testable import BlindersCore

final class LanguageTests: XCTestCase {
    func testLanguageCodeUsesTheFirstPreferredTag() {
        let cases: [(String?, String)] = [
            (nil, "en"),
            ("", "en"),
            ("en", "en"),
            ("en-US", "en"),
            ("EN", "en"),
            ("pt-BR", "en"),
            (" ko", "en"),
            ("ko", "ko"),
            ("ko-KR", "ko"),
            ("KO-kr", "ko"),
            ("korean", "ko"),
            ("ja", "ja"),
            ("ja-JP", "ja"),
            ("javascript", "ja"),
            ("zh", "zh"),
            ("zh-Hans", "zh"),
            ("zh-Hant-TW", "zh"),
            ("ZH", "zh"),
            ("es", "es"),
            ("es-MX", "es"),
            ("es-419", "es"),
            ("de", "de"),
            ("de-AT", "de"),
            ("DE-ch", "de"),
            ("fr", "fr"),
            ("fr-CA", "fr"),
            ("french", "fr"),
        ]
        for (preferred, code) in cases {
            XCTAssertEqual(languageCode(preferred: preferred), code, "\(preferred ?? "nil")")
        }
    }

    func testLocalizedStringFallsBackToEnglishThenEmpty() {
        XCTAssertEqual(localizedString(["ko": "안녕", "en": "Hi"], code: "ko"), "안녕")
        XCTAssertEqual(localizedString(["en": "Hi"], code: "fr"), "Hi")
        XCTAssertEqual(localizedString(["en": "Hi"], code: "en"), "Hi")
        XCTAssertEqual(localizedString([:], code: "en"), "")
        XCTAssertEqual(localizedString(["ko": "안녕"], code: "fr"), "")
        XCTAssertEqual(localizedString(["ko": ""], code: "ko"), "")
        XCTAssertEqual(localizedString(["KO": "no"], code: "ko"), "")
    }
}
