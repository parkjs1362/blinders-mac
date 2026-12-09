import AppKit
import Carbon
import ServiceManagement
import BlindersCore

enum Copy {
    static var code: String {
        languageCode(preferred: Locale.preferredLanguages.first)
    }

    static func s(_ strings: [String: String]) -> String {
        let value = copyString(code: code, strings: strings)
        if value.isEmpty && !strings.isEmpty {
            Log.error(Log.app, "missing copy for \(code)")
        }
        return value
    }
}

extension Notification.Name {
    static let blindersShow = Notification.Name("com.joonit.blinders.show")
}

final class Hotkey {
    var onFire: () -> Void = {}
    private(set) var registrationError: OSStatus = 0
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?

    func install() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        let target = GetEventDispatcherTarget()
        let installStatus = InstallEventHandler(target, { _, _, user in
            guard let user else { return noErr }
            Unmanaged<Hotkey>.fromOpaque(user).takeUnretainedValue().onFire()
            return noErr
        }, 1, &spec, refcon, &handler)

        let hotKeyID = EventHotKeyID(signature: FourCharCode(0x424C4E44), id: 1)
        let modifiers = UInt32(cmdKey | optionKey | controlKey)
        let registerStatus = RegisterEventHotKey(UInt32(kVK_ANSI_D), modifiers, hotKeyID, target, 0, &hotKey)
        registrationError = hotkeyStatus(install: installStatus, register: registerStatus)
        if registrationError != 0 {
            Log.error(Log.app, "hotkey registration failed: \(registrationError)")
        }
    }
}

final class AppController: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let menu = NSMenu()
    private let focus = FocusMonitor()
    private let overlay = Overlay()
    private let hotkey = Hotkey()
    private var monitors: [Any] = []
    private var percent: Int
    private var savedPercent: Int
    private var pauseUntil: Date?
    private var pauseTimer: Timer?
    private var loginError: String?
    private var showInMenuBar: Bool
    private var showInDock: Bool
    private var presenceNote: String?
    private var fnDown = false
    private var wasShowing = false
    private var scrollBucket: CGFloat = 0
    private var settings: SettingsPanel?

    override init() {
        let defaults = UserDefaults.standard
        let percentRead = intPreference(defaults.object(forKey: "percent"))
        let percentNorm = normalizePercent(percentRead.value)
        percent = percentNorm.value
        let savedRead = intPreference(defaults.object(forKey: "savedPercent"))
        let savedNorm = normalizeSavedPercent(savedRead.value, percent: percent)
        savedPercent = savedNorm.value
        let menuRead = boolPreference(defaults.object(forKey: "showInMenuBar"))
        let dockRead = boolPreference(defaults.object(forKey: "showInDock"))
        let presence = resolvePresence(menuBar: menuRead.value, dock: dockRead.value)
        showInMenuBar = presence.menuBar
        showInDock = presence.dock
        super.init()
        reportPreferences(
            percentRead: percentRead,
            percentNorm: percentNorm,
            savedRead: savedRead,
            savedNorm: savedNorm,
            menuRead: menuRead,
            dockRead: dockRead,
            presence: presence
        )
        if presence.repairedBothOff { storePresence() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if !runDimTargetSelfCheck() {
            Log.error(Log.app, "dimTarget self-check failed")
            assertionFailure("dimTarget self-check failed")
        }
        if !axCodesMatchSDK() {
            Log.error(Log.app, "AX code self-check failed")
            assertionFailure("AX code self-check failed")
        }
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns") {
            if let image = NSImage(contentsOf: url) {
                NSApp.applicationIconImage = image
            } else {
                Log.error(Log.app, "AppIcon.icns could not be read")
            }
        } else {
            Log.error(Log.app, "AppIcon.icns is missing from the bundle")
        }
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.isVisible = true
        menu.delegate = self
        if let button = statusItem.button {
            button.title = "B"
            button.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
            button.target = self
            button.action = #selector(showMenu)
            if let image = NSImage(systemSymbolName: "rectangle.lefthalf.filled", accessibilityDescription: "Blinders") {
                image.isTemplate = true
                image.size = NSSize(width: 16, height: 16)
                button.image = image
                button.imagePosition = .imageLeading
            }
        }
        installQuitMenu()
        applyPresence(restoreSettings: false)
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(showMenu),
            name: .blindersShow,
            object: nil,
            suspensionBehavior: .deliverImmediately
        )
        hotkey.onFire = { [weak self] in self?.primaryAction() }
        focus.onChange = { [weak self] in self?.render() }
        focus.start()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        render()
        DispatchQueue.main.async { [weak self] in
            guard let self, !accessibilityTrusted(prompt: false) else { return }
            self.showSettings()
        }
    }

    @objc func showMenu() {
        showSettings()
    }

    private func showSettings() {
        let panel = settings ?? makeSettings()
        settings = panel
        refreshSettings()
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) })
            ?? NSScreen.main
            ?? NSScreen.screens.first else {
            Log.error(Log.app, "no display available for settings")
            return
        }
        panel.show(on: screen)
    }

    private func makeSettings() -> SettingsPanel {
        let panel = SettingsPanel()
        panel.onEnabled = { [weak self] on in
            guard let self else { return }
            if on {
                if self.percent == 0 { self.percent = self.savedPercent >= 10 ? self.savedPercent : 50 }
            } else if self.percent > 0 {
                self.savedPercent = self.percent
                self.percent = 0
            }
            self.store()
            self.render()
        }
        panel.onPercent = { [weak self] value in
            guard let self else { return }
            self.savedPercent = value
            self.percent = value
            self.store()
            self.render()
        }
        panel.onPause = { [weak self] minutes in self?.pause(minutes: minutes) }
        panel.onResume = { [weak self] in self?.clearPause() }
        panel.onLogin = { [weak self] in
            self?.toggleLogin()
            self?.refreshSettings()
        }
        panel.onMenuBar = { [weak self] on in self?.setMenuBar(on) }
        panel.onDock = { [weak self] on in self?.setDock(on) }
        panel.onQuit = { NSApp.terminate(nil) }
        panel.onOpenAX = { [weak self] in self?.openAX() }
        return panel
    }

    private func setMenuBar(_ on: Bool) {
        guard on || showInDock else {
            presenceNote = keepOneVisible
            refreshSettings()
            return
        }
        presenceNote = nil
        showInMenuBar = on
        storePresence()
        applyPresence(restoreSettings: true)
        refreshSettings()
    }

    private func setDock(_ on: Bool) {
        guard on || showInMenuBar else {
            presenceNote = keepOneVisible
            refreshSettings()
            return
        }
        presenceNote = nil
        showInDock = on
        storePresence()
        applyPresence(restoreSettings: true)
        refreshSettings()
    }

    private var keepOneVisible: String {
        Copy.s([
            "en": "Keep the menu bar or the Dock visible.",
            "ko": "메뉴 막대나 독 중 하나는 켜 두세요.",
            "ja": "メニューバーか Dock のどちらかは表示したままにしてください。",
            "zh": "请保留菜单栏或程序坞中的至少一个。",
            "es": "Deja visible la barra de menús o el Dock.",
            "de": "Lass die Menüleiste oder das Dock sichtbar.",
            "fr": "Laissez la barre des menus ou le Dock visible.",
        ])
    }

    /// Accessory policy drops the Dock icon and can order the settings window out. Put it back.
    private func applyPresence(restoreSettings: Bool) {
        if statusItem != nil { statusItem.isVisible = showInMenuBar }
        let policy: NSApplication.ActivationPolicy = showInDock ? .regular : .accessory
        if NSApp.activationPolicy() != policy {
            NSApp.setActivationPolicy(policy)
        }
        guard restoreSettings, let window = settings?.window else { return }
        DispatchQueue.main.async {
            window.level = .floating
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private func installQuitMenu() {
        let appMenu = NSMenu()
        let quit = NSMenuItem(
            title: Copy.s([
                "en": "Quit Blinders",
                "ko": "Blinders 종료",
                "ja": "Blinders を終了",
                "zh": "退出 Blinders",
                "es": "Salir de Blinders",
                "de": "Blinders beenden",
                "fr": "Quitter Blinders",
            ]),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appMenu.addItem(quit)
        let appItem = NSMenuItem()
        appItem.submenu = appMenu
        let main = NSMenu()
        main.addItem(appItem)
        NSApp.mainMenu = main
    }

    private func refreshSettings() {
        settings?.refresh(
            trusted: accessibilityTrusted(prompt: false),
            enabled: percent > 0,
            percent: percent == 0 ? savedPercent : percent,
            pausedMinutes: isPaused ? remainingMinutes() : nil,
            loginOn: loginIsOn(),
            loginError: loginError,
            menuBarOn: showInMenuBar,
            dockOn: showInDock,
            presenceNote: presenceNote
        )
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let trusted = accessibilityTrusted(prompt: false)
        if !trusted {
            menu.addItem(item(Copy.s([
                "en": "Open Accessibility Settings",
                "ko": "손쉬운 사용 설정 열기",
                "ja": "アクセシビリティ設定を開く",
                "zh": "打开辅助功能设置",
                "es": "Abrir Ajustes de accesibilidad",
                "de": "Bedienungshilfen öffnen",
                "fr": "Ouvrir Accessibilité",
            ]), #selector(openAX)))
            let note = item(Copy.s([
                "en": "Dimming stays off until Accessibility is allowed",
                "ko": "권한이 없으면 창을 어둡게 하지 않습니다",
                "ja": "許可するまで暗くしません",
                "zh": "未允许前不会变暗",
                "es": "No se atenúa hasta permitir Accesibilidad",
                "de": "Ohne Bedienungshilfen bleibt es hell",
                "fr": "Pas d'assombrissement sans Accessibilité",
            ]), nil)
            note.isEnabled = false
            menu.addItem(note)
            menu.addItem(.separator())
        }

        if isPaused {
            let minutes = remainingMinutes()
            menu.addItem(item(Copy.s([
                "en": "Resume · \(minutes) min",
                "ko": "다시 켜기 · \(minutes)분",
                "ja": "再開 · \(minutes)分",
                "zh": "恢复 · \(minutes)分钟",
                "es": "Reanudar · \(minutes) min",
                "de": "Fortsetzen · \(minutes) Min.",
                "fr": "Reprendre · \(minutes) min",
            ]), #selector(resume)))
            menu.addItem(item(Copy.s([
                "en": "Turn Off", "ko": "끄기", "ja": "オフ", "zh": "关闭", "es": "Apagar", "de": "Ausschalten", "fr": "Éteindre",
            ]), #selector(turnOffAction)))
        } else if percent > 0 {
            let off = item(Copy.s([
                "en": "Turn Off", "ko": "끄기", "ja": "オフ", "zh": "关闭", "es": "Apagar", "de": "Ausschalten", "fr": "Éteindre",
            ]), #selector(primary))
            off.state = (trusted && !fnDown) ? .on : .off
            menu.addItem(off)
        } else {
            menu.addItem(item(Copy.s([
                "en": "Turn On", "ko": "켜기", "ja": "オン", "zh": "打开", "es": "Encender", "de": "Einschalten", "fr": "Allumer",
            ]), #selector(primary)))
        }

        let brightness = percent == 0
            ? Copy.s([
                "en": "Brightness off", "ko": "밝기 꺼짐", "ja": "明るさ オフ", "zh": "亮度 关", "es": "Brillo apagado", "de": "Helligkeit aus", "fr": "Luminosité désactivée",
            ])
            : Copy.s([
                "en": "Brightness \(percent)%", "ko": "밝기 \(percent)%", "ja": "明るさ \(percent)%", "zh": "亮度 \(percent)%", "es": "Brillo \(percent)%", "de": "Helligkeit \(percent)%", "fr": "Luminosité \(percent)%",
            ])
        let label = item(brightness, nil)
        label.isEnabled = false
        menu.addItem(label)
        menu.addItem(item(Copy.s([
            "en": "Darker", "ko": "더 어둡게", "ja": "より暗く", "zh": "更暗", "es": "Más oscuro", "de": "Dunkler", "fr": "Plus sombre",
        ]), #selector(darker)))
        menu.addItem(item(Copy.s([
            "en": "Brighter", "ko": "더 밝게", "ja": "より明るく", "zh": "更亮", "es": "Más claro", "de": "Heller", "fr": "Plus clair",
        ]), #selector(brighter)))
        menu.addItem(.separator())
        menu.addItem(item(Copy.s([
            "en": "Pause for 10 minutes", "ko": "10분 일시정지", "ja": "10分一時停止", "zh": "暂停 10 分钟", "es": "Pausa de 10 minutos", "de": "10 Minuten pausieren", "fr": "Pause de 10 minutes",
        ]), #selector(pause10)))
        menu.addItem(item(Copy.s([
            "en": "Pause for 1 hour", "ko": "1시간 일시정지", "ja": "1時間一時停止", "zh": "暂停 1 小时", "es": "Pausa de 1 hora", "de": "1 Stunde pausieren", "fr": "Pause d'1 heure",
        ]), #selector(pause60)))
        menu.addItem(.separator())
        let login = item(Copy.s([
            "en": "Launch at Login", "ko": "로그인 시 실행", "ja": "ログイン時に開く", "zh": "登录时打开", "es": "Abrir al iniciar sesión", "de": "Beim Anmelden öffnen", "fr": "Ouvrir à la connexion",
        ]), #selector(loginAction))
        login.state = loginIsOn() ? .on : .off
        menu.addItem(login)
        if let loginError {
            let errorItem = item(Copy.s([
                "en": "Login item failed: \(loginError)",
                "ko": "로그인 항목 실패: \(loginError)",
                "ja": "ログイン項目に失敗: \(loginError)",
                "zh": "登录项失败: \(loginError)",
                "es": "Error al iniciar sesión: \(loginError)",
                "de": "Anmeldeobjekt fehlgeschlagen: \(loginError)",
                "fr": "Échec de l'ouverture à la connexion: \(loginError)",
            ]), nil)
            errorItem.isEnabled = false
            menu.addItem(errorItem)
        }
        if hotkey.registrationError != noErr {
            let errorItem = item("Hotkey \(hotkey.registrationError)", nil)
            errorItem.isEnabled = false
            menu.addItem(errorItem)
        }
        menu.addItem(.separator())
        menu.addItem(item(Copy.s([
            "en": "Quit", "ko": "종료", "ja": "終了", "zh": "退出", "es": "Salir", "de": "Beenden", "fr": "Quitter",
        ]), #selector(quit)))
    }

    private func render() {
        guard statusItem != nil else { return }
        let trusted = accessibilityTrusted(prompt: false)
        refreshSettings()
        let show = trusted && percent > 0 && !isPaused && !fnDown
        let animated = show != wasShowing
        wasShowing = show
        if !show {
            overlay.apply(target: .hidden, percent: percent, covered: nil, animated: animated)
        } else {
            let info = focus.info
            overlay.apply(
                target: dimTarget(bundleID: info.bundleID, windowID: info.windowID),
                percent: percent,
                covered: coveredDisplayID(frame: info.frame),
                animated: animated
            )
        }
        let active = show
        statusItem.button?.appearsDisabled = !active
    }

    private func primaryAction() {
        if isPaused {
            clearPause()
            return
        }
        if percent == 0 {
            percent = savedPercent >= 10 ? savedPercent : 50
        } else {
            savedPercent = percent
            percent = 0
        }
        store()
        render()
    }

    private func step(_ delta: Int) {
        let snapped = min(100, max(0, ((percent + delta) / 10) * 10))
        if snapped > 0 { savedPercent = snapped }
        percent = snapped
        store()
        render()
    }

    private func pause(minutes: Int) {
        guard let deadline = pauseDeadline(minutes: minutes, now: Date()) else {
            Log.error(Log.app, "ignored pause of \(minutes) minutes")
            return
        }
        pauseUntil = deadline
        armPause()
        render()
    }

    private func clearPause() {
        pauseUntil = nil
        pauseTimer?.invalidate()
        pauseTimer = nil
        render()
    }

    private var isPaused: Bool {
        guard pauseIsActive(until: pauseUntil, now: Date()) else {
            if pauseUntil != nil { self.pauseUntil = nil }
            return false
        }
        return true
    }

    private func armPause() {
        pauseTimer?.invalidate()
        guard let pauseUntil else { return }
        let left = pauseUntil.timeIntervalSinceNow
        guard left > 0 else { return }
        let timer = Timer(timeInterval: left, repeats: false) { [weak self] _ in
            self?.pauseUntil = nil
            self?.render()
        }
        RunLoop.main.add(timer, forMode: .common)
        pauseTimer = timer
    }

    private func remainingMinutes() -> Int {
        guard let pauseUntil else { return 1 }
        return remainingPauseMinutes(until: pauseUntil, now: Date())
    }

    private func store() {
        UserDefaults.standard.set(percent, forKey: "percent")
        UserDefaults.standard.set(savedPercent, forKey: "savedPercent")
    }

    private func storePresence() {
        UserDefaults.standard.set(showInMenuBar, forKey: "showInMenuBar")
        UserDefaults.standard.set(showInDock, forKey: "showInDock")
    }

    private func loginIsOn() -> Bool {
        SMAppService.mainApp.status == .enabled
    }

    private func toggleLogin() {
        do {
            if loginIsOn() {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
            loginError = nil
        } catch {
            loginError = loginFailureText(error.localizedDescription)
            Log.errorPrivate(Log.app, "login item update failed: \(loginError ?? "")")
        }
    }

    private func loginFailureText(_ description: String) -> String {
        if let text = nonemptyMessage(description) { return text }
        return Copy.s([
            "en": "Could not update the login item.",
            "ko": "로그인 항목을 바꾸지 못했습니다.",
            "ja": "ログイン項目を変更できませんでした。",
            "zh": "无法更新登录项。",
            "es": "No se pudo cambiar el arranque de sesión.",
            "de": "Anmeldeobjekt konnte nicht geändert werden.",
            "fr": "Impossible de modifier l'ouverture à la connexion.",
        ])
    }

    private func reportPreferences(
        percentRead: PreferenceRead<Int>,
        percentNorm: (value: Int, adjusted: Bool),
        savedRead: PreferenceRead<Int>,
        savedNorm: (value: Int, adjusted: Bool),
        menuRead: PreferenceRead<Bool>,
        dockRead: PreferenceRead<Bool>,
        presence: Presence
    ) {
        if case .invalid = percentRead {
            Log.error(Log.app, "percent preference has an unexpected type")
        } else if percentNorm.adjusted, let raw = percentRead.value {
            Log.error(Log.app, "percent preference \(raw) adjusted to \(percentNorm.value)")
        }
        if case .invalid = savedRead {
            Log.error(Log.app, "savedPercent preference has an unexpected type")
        } else if savedNorm.adjusted, let raw = savedRead.value {
            Log.error(Log.app, "savedPercent preference \(raw) adjusted to \(savedNorm.value)")
        }
        if case .invalid = menuRead {
            Log.error(Log.app, "showInMenuBar preference has an unexpected type")
        }
        if case .invalid = dockRead {
            Log.error(Log.app, "showInDock preference has an unexpected type")
        }
        if presence.repairedBothOff {
            Log.error(Log.app, "menu bar and Dock were both off; showing both")
        }
    }

    private func installMonitors() {
        let mask: NSEvent.EventTypeMask = [.scrollWheel, .flagsChanged]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] event in
            self?.handle(event)
        }) {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            self?.handle(event)
            return event
        }) {
            monitors.append(local)
        }
    }

    private func handle(_ event: NSEvent) {
        if event.type == .flagsChanged {
            let down = event.modifierFlags.contains(.function)
            if down != fnDown {
                fnDown = down
                render()
            }
            return
        }
        guard event.type == .scrollWheel, pointerOverStatusItem() else { return }
        let delta = event.scrollingDeltaY
        if event.hasPreciseScrollingDeltas {
            scrollBucket += delta
            while scrollBucket >= 8 {
                scrollBucket -= 8
                step(10)
            }
            while scrollBucket <= -8 {
                scrollBucket += 8
                step(-10)
            }
        } else if delta > 0 {
            step(10)
        } else if delta < 0 {
            step(-10)
        }
    }

    private func pointerOverStatusItem() -> Bool {
        guard let frame = statusItem.button?.window?.frame else { return false }
        return frame.contains(NSEvent.mouseLocation)
    }

    private func item(_ title: String, _ action: Selector?) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
        entry.target = self
        return entry
    }

    @objc private func primary() { primaryAction() }
    @objc private func turnOffAction() {
        if percent > 0 { savedPercent = percent }
        percent = 0
        pauseUntil = nil
        pauseTimer?.invalidate()
        pauseTimer = nil
        store()
        render()
    }
    @objc private func resume() { clearPause() }
    @objc private func darker() { step(10) }
    @objc private func brighter() { step(-10) }
    @objc private func pause10() { pause(minutes: 10) }
    @objc private func pause60() { pause(minutes: 60) }
    @objc private func loginAction() { toggleLogin() }
    @objc private func openAX() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility") else {
            Log.error(Log.app, "accessibility settings URL was invalid")
            return
        }
        if !NSWorkspace.shared.open(url) {
            Log.error(Log.app, "could not open Accessibility settings")
        }
    }
    @objc private func quit() { NSApp.terminate(nil) }
    @objc private func screensChanged() { render() }
}

@main
enum Main {
    static var keep: AppController?

    static func main() {
        if CommandLine.arguments.contains("--self-check") {
            let dim = runDimTargetSelfCheck()
            let ax = axCodesMatchSDK()
            if !dim { fputs("dimTarget self-check failed\n", stderr) }
            if !ax { fputs("AX code self-check failed\n", stderr) }
            exit(dim && ax ? 0 : 1)
        }
        let app = NSApplication.shared
        let showDock = UserDefaults.standard.object(forKey: "showInDock") as? Bool ?? true
        app.setActivationPolicy(showDock ? .regular : .accessory)
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: "com.joonit.blinders")
            .filter { $0.processIdentifier != getpid() }
        if !others.isEmpty {
            DistributedNotificationCenter.default().postNotificationName(
                .blindersShow,
                object: nil,
                userInfo: nil,
                deliverImmediately: true
            )
            exit(0)
        }
        let controller = AppController()
        keep = controller
        app.delegate = controller
        app.run()
    }
}
