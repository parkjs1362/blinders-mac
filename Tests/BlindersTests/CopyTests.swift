import XCTest
@testable import Blinders

final class CopyTests: XCTestCase {
    func testLanguageCodeUsesThePrefixOrder() {
        let samples: [(String?, String)] = [
            (nil, "en"),
            ("", "en"),
            ("en", "en"),
            ("en-US", "en"),
            ("EN", "en"),
            ("ko", "ko"),
            ("ko-KR", "ko"),
            ("KO-kr", "ko"),
            ("kok", "ko"),
            ("ja", "ja"),
            ("ja-JP", "ja"),
            ("zh", "zh"),
            ("zh-Hans", "zh"),
            ("zh-Hant-TW", "zh"),
            ("ZH-CN", "zh"),
            ("es", "es"),
            ("es-MX", "es"),
            ("es-de", "es"),
            ("de", "de"),
            ("de-AT", "de"),
            ("de-fr", "de"),
            ("fr", "fr"),
            ("fr-CA", "fr"),
            ("french", "fr"),
            ("pt-BR", "en"),
            ("it", "en"),
            (" ja", "en"),
            ("enfr", "en"),
        ]
        for (input, expected) in samples {
            XCTAssertEqual(copyLanguageCode(input), expected, input ?? "nil")
        }
    }

    func testCopyFallsBackToEnglishThenEmpty() {
        XCTAssertEqual(Copy.code, copyLanguageCode(Locale.preferredLanguages.first))
        XCTAssertEqual(Copy.s(["en": "Hello"]), "Hello")
        XCTAssertEqual(Copy.s([:]), "")
        XCTAssertEqual(Copy.s(["pt": "Olá"]), "")
        XCTAssertEqual(Copy.s(["en": "Hello", Copy.code: "Local"]), "Local")
    }
}
