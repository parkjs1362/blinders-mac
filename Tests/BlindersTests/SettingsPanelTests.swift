import AppKit
import XCTest
@testable import Blinders

final class SettingsPanelTests: XCTestCase {
    func testRefreshUpdatesControlsWithoutFiringCallbacks() throws {
        let panel = SettingsPanel()
        defer { panel.window.close() }
        XCTAssertFalse(panel.window.isVisible)
        XCTAssertEqual(panel.window.minSize, NSSize(width: 680, height: 460))
        XCTAssertEqual(panel.window.title, Copy.s([
            "en": "Settings", "ko": "설정", "ja": "設定", "zh": "设置", "es": "Ajustes", "de": "Einstellungen", "fr": "Réglages",
        ]))

        var hits: [String] = []
        panel.onEnabled = { hits.append("enabled \($0)") }
        panel.onPercent = { hits.append("percent \($0)") }
        panel.onPause = { hits.append("pause \($0)") }
        panel.onResume = { hits.append("resume") }
        panel.onLogin = { hits.append("login") }
        panel.onMenuBar = { hits.append("menu \($0)") }
        panel.onDock = { hits.append("dock \($0)") }
        panel.onQuit = { hits.append("quit") }
        panel.onOpenAX = { hits.append("ax") }

        panel.refresh(
            trusted: true,
            enabled: true,
            percent: 100,
            pausedMinutes: 3,
            loginOn: true,
            loginError: nil,
            menuBarOn: true,
            dockOn: false,
            presenceNote: nil
        )
        XCTAssertEqual(hits, [])

        let root = try XCTUnwrap(panel.window.contentView)
        let slider = try XCTUnwrap(descendants(of: root, as: NSSlider.self).first)
        XCTAssertEqual(slider.integerValue, 90)
        XCTAssertTrue(visibleText(in: root).contains("90%"))
        XCTAssertEqual(try XCTUnwrap(descendants(of: root, as: NSSwitch.self).first).state, .on)
        XCTAssertTrue(customBoxes(in: root).allSatisfy(\.isHidden))
        XCTAssertTrue(visibleText(in: root).contains { $0.contains("3") })
        let resume = try XCTUnwrap(button(titled: resumeTitle, in: root))
        XCTAssertFalse(resume.isHidden)

        panel.refresh(
            trusted: false,
            enabled: false,
            percent: 4,
            pausedMinutes: nil,
            loginOn: false,
            loginError: "not now",
            menuBarOn: false,
            dockOn: true,
            presenceNote: "keep one"
        )
        XCTAssertEqual(hits, [])
        XCTAssertEqual(slider.integerValue, 10)
        XCTAssertTrue(visibleText(in: root).contains("10%"))
        XCTAssertFalse(visibleText(in: root).contains("90%"))
        XCTAssertEqual(try XCTUnwrap(descendants(of: root, as: NSSwitch.self).first).state, .off)
        XCTAssertTrue(customBoxes(in: root).contains { !$0.isHidden })
        XCTAssertTrue(resume.isHidden)

        try XCTUnwrap(button(titled: "  " + appTitle, in: root)).performClick(nil)
        XCTAssertTrue(visibleText(in: root).contains("not now"))
        XCTAssertTrue(visibleText(in: root).contains("keep one"))
        XCTAssertEqual(try XCTUnwrap(button(titled: menuBarTitle, in: root)).state, .off)
        XCTAssertEqual(try XCTUnwrap(button(titled: dockTitle, in: root)).state, .on)
        XCTAssertEqual(try XCTUnwrap(button(titled: loginTitle, in: root)).state, .off)
        try XCTUnwrap(button(titled: dimmingTitle, in: root)).performClick(nil)

        slider.integerValue = 99
        XCTAssertTrue(slider.sendAction(slider.action, to: slider.target))
        XCTAssertEqual(hits, ["percent 90"])
        XCTAssertTrue(visibleText(in: root).contains("90%"))

        let power = try XCTUnwrap(descendants(of: root, as: NSSwitch.self).first)
        power.state = .on
        XCTAssertTrue(power.sendAction(power.action, to: power.target))
        XCTAssertEqual(hits, ["percent 90", "enabled true"])
    }

    func testSidebarReachesAboutAndButtonsOnlyCallTheirCallbacks() throws {
        let panel = SettingsPanel()
        defer { panel.window.close() }
        var pauses: [Int] = []
        var resume = 0
        var quit = 0
        var ax = 0
        var login = 0
        panel.onPause = { pauses.append($0) }
        panel.onResume = { resume += 1 }
        panel.onQuit = { quit += 1 }
        panel.onOpenAX = { ax += 1 }
        panel.onLogin = { login += 1 }

        let root = try XCTUnwrap(panel.window.contentView)
        panel.refresh(
            trusted: false,
            enabled: true,
            percent: 40,
            pausedMinutes: 8,
            loginOn: false,
            loginError: nil,
            menuBarOn: true,
            dockOn: true,
            presenceNote: nil
        )
        try XCTUnwrap(button(titled: pause10Title, in: root)).performClick(nil)
        try XCTUnwrap(button(titled: pause60Title, in: root)).performClick(nil)
        try XCTUnwrap(button(titled: resumeTitle, in: root)).performClick(nil)
        try XCTUnwrap(button(titled: accessibilityTitle, in: root)).performClick(nil)
        XCTAssertEqual(pauses, [10, 60])
        XCTAssertEqual(resume, 1)
        XCTAssertEqual(ax, 1)

        try XCTUnwrap(button(titled: "  " + appTitle, in: root)).performClick(nil)
        try XCTUnwrap(button(titled: loginTitle, in: root)).performClick(nil)
        try XCTUnwrap(button(titled: quitTitle, in: root)).performClick(nil)
        XCTAssertEqual(login, 1)
        XCTAssertEqual(quit, 1)

        try XCTUnwrap(button(titled: "  " + aboutTitle, in: root)).performClick(nil)
        XCTAssertTrue(visibleText(in: root).contains("Blinders"))

        panel.refresh(
            trusted: true,
            enabled: true,
            percent: 50,
            pausedMinutes: nil,
            loginOn: false,
            loginError: nil,
            menuBarOn: true,
            dockOn: true,
            presenceNote: nil
        )
        let trustedText = visibleText(in: root)
        panel.refresh(
            trusted: false,
            enabled: true,
            percent: 50,
            pausedMinutes: nil,
            loginOn: false,
            loginError: nil,
            menuBarOn: true,
            dockOn: true,
            presenceNote: nil
        )
        let untrustedText = visibleText(in: root)
        XCTAssertNotEqual(trustedText, untrustedText)
        XCTAssertTrue(trustedText.contains("Blinders"))
        XCTAssertTrue(untrustedText.contains("Blinders"))

        try XCTUnwrap(button(titled: accessibilityTitle, in: root)).performClick(nil)
        XCTAssertEqual(ax, 2)
        XCTAssertEqual(pauses, [10, 60])
        XCTAssertEqual(quit, 1)
    }
}

private let resumeTitle = Copy.s([
    "en": "Resume", "ko": "다시 켜기", "ja": "再開", "zh": "恢复", "es": "Reanudar", "de": "Fortsetzen", "fr": "Reprendre",
])

private let menuBarTitle = Copy.s([
    "en": "Show in the menu bar", "ko": "메뉴 막대에 표시", "ja": "メニューバーに表示",
    "zh": "在菜单栏中显示", "es": "Mostrar en la barra de menús", "de": "In der Menüleiste anzeigen", "fr": "Afficher dans la barre des menus",
])

private let dockTitle = Copy.s([
    "en": "Show in the Dock", "ko": "독에 표시", "ja": "Dock に表示",
    "zh": "在程序坞中显示", "es": "Mostrar en el Dock", "de": "Im Dock anzeigen", "fr": "Afficher dans le Dock",
])

private let loginTitle = Copy.s([
    "en": "Launch at login", "ko": "로그인 시 실행", "ja": "ログイン時に開く",
    "zh": "登录时打开", "es": "Abrir al iniciar sesión", "de": "Beim Anmelden öffnen", "fr": "Ouvrir à la connexion",
])

private let aboutTitle = Copy.s([
    "en": "About", "ko": "정보", "ja": "情報", "zh": "关于", "es": "Acerca de", "de": "Info", "fr": "À propos",
])

private let appTitle = Copy.s([
    "en": "App", "ko": "앱", "ja": "アプリ", "zh": "应用", "es": "App", "de": "App", "fr": "App",
])

private let dimmingTitle = "  " + Copy.s([
    "en": "Dimming", "ko": "어둡게", "ja": "暗くする", "zh": "变暗", "es": "Atenuación", "de": "Abdunkeln", "fr": "Assombrissement",
])

private let pause10Title = Copy.s([
    "en": "10 min", "ko": "10분", "ja": "10分", "zh": "10分钟", "es": "10 min", "de": "10 Min.", "fr": "10 min",
])

private let pause60Title = Copy.s([
    "en": "1 hour", "ko": "1시간", "ja": "1時間", "zh": "1小时", "es": "1 hora", "de": "1 Stunde", "fr": "1 heure",
])

private let accessibilityTitle = Copy.s([
    "en": "Open Accessibility", "ko": "손쉬운 사용 열기", "ja": "アクセシビリティを開く",
    "zh": "打开辅助功能", "es": "Abrir Accesibilidad", "de": "Bedienungshilfen öffnen", "fr": "Ouvrir Accessibilité",
])

private let quitTitle = Copy.s([
    "en": "Quit Blinders", "ko": "Blinders 종료", "ja": "Blinders を終了",
    "zh": "退出 Blinders", "es": "Salir de Blinders", "de": "Blinders beenden", "fr": "Quitter Blinders",
])

private func descendants<T: NSView>(of root: NSView, as: T.Type) -> [T] {
    var found: [T] = []
    if let match = root as? T { found.append(match) }
    for child in root.subviews {
        found.append(contentsOf: descendants(of: child, as: T.self))
    }
    return found
}

private func visibleText(in root: NSView) -> [String] {
    descendants(of: root, as: NSTextField.self)
        .filter { !$0.isHidden && !$0.stringValue.isEmpty }
        .map(\.stringValue)
}

private func customBoxes(in root: NSView) -> [NSBox] {
    descendants(of: root, as: NSBox.self).filter { $0.boxType == .custom }
}

private func button(titled title: String, in root: NSView) -> NSButton? {
    descendants(of: root, as: NSButton.self).first { $0.title == title }
}
