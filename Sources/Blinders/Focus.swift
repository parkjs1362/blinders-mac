import AppKit
import ApplicationServices
import BlindersCore

// Private, but it is the call that returns a window number with only the
// Accessibility permission. Screen Recording is not required.
@_silgen_name("_AXUIElementGetWindow")
private func axWindowID(_ element: AXUIElement, _ identifier: UnsafeMutablePointer<CGWindowID>) -> AXError

func accessibilityTrusted(prompt: Bool) -> Bool {
    guard prompt else { return AXIsProcessTrusted() }
    let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    let options = [key: true] as CFDictionary
    return AXIsProcessTrustedWithOptions(options)
}

func readFront() -> FrontInfo {
    guard let app = NSWorkspace.shared.frontmostApplication else {
        return FrontInfo(bundleID: nil, windowID: nil, frame: nil)
    }
    let bundleID = app.bundleIdentifier
    let element = AXUIElementCreateApplication(app.processIdentifier)
    var ref: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, kAXFocusedWindowAttribute as CFString, &ref) == .success,
          let ref else {
        return FrontInfo(bundleID: bundleID, windowID: nil, frame: nil)
    }
    let window = ref as! AXUIElement
    var wid: CGWindowID = 0
    let copySucceeded = axWindowID(window, &wid) == .success
    return FrontInfo(
        bundleID: bundleID,
        windowID: resolvedWindowID(copySucceeded: copySucceeded, rawID: wid),
        frame: axFrame(window)
    )
}

func coveredDisplayID(frame: BlindersRect?) -> CGDirectDisplayID? {
    let screens = NSScreen.screens.map { screen in
        DisplayBounds(
            id: screen.displayID,
            frame: BlindersRect(
                x: Double(screen.frame.origin.x),
                y: Double(screen.frame.origin.y),
                width: Double(screen.frame.width),
                height: Double(screen.frame.height)
            )
        )
    }
    return coveredDisplay(frame: frame, screens: screens)
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        return (deviceDescription[key] as? NSNumber)?.uint32Value ?? 0
    }
}

private func axFrame(_ element: AXUIElement) -> BlindersRect? {
    var positionRef: CFTypeRef?
    var sizeRef: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &positionRef) == .success,
          AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeRef) == .success,
          let positionRef, let sizeRef else { return nil }
    var position = CGPoint.zero
    var size = CGSize.zero
    guard AXValueGetValue(positionRef as! AXValue, .cgPoint, &position),
          AXValueGetValue(sizeRef as! AXValue, .cgSize, &size) else { return nil }
    let screens = NSScreen.screens.map { screen in
        ScreenOrigin(
            x: Double(screen.frame.origin.x),
            y: Double(screen.frame.origin.y),
            height: Double(screen.frame.height)
        )
    }
    return convertedWindowFrame(
        axX: Double(position.x),
        axY: Double(position.y),
        axWidth: Double(size.width),
        axHeight: Double(size.height),
        screens: screens
    )
}

final class FocusMonitor {
    var onChange: () -> Void = {}
    private(set) var info = FrontInfo(bundleID: nil, windowID: nil, frame: nil)
    private var observer: AXObserver?
    private var observedPID: pid_t = -1
    private var timer: Timer?
    private var scheduler = PollScheduler()
    private var last = FrontInfo(bundleID: nil, windowID: nil, frame: nil)

    func start() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refresh(force: true)
        }
        center.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refresh(force: true)
        }
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.poll()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        refresh(force: true)
    }

    private func poll() {
        refresh(force: scheduler.poll())
    }

    private func refresh(force: Bool) {
        if let app = NSWorkspace.shared.frontmostApplication {
            watch(pid: app.processIdentifier)
        }
        let next = readFront()
        if shouldPublishFront(force: force, next: next, last: last) {
            last = next
            info = next
            onChange()
        }
    }

    private func watch(pid: pid_t) {
        if pid == observedPID, observer != nil { return }
        clearObserver()
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        var created: AXObserver?
        let err = AXObserverCreate(pid, { _, _, _, ref in
            guard let ref else { return }
            let monitor = Unmanaged<FocusMonitor>.fromOpaque(ref).takeUnretainedValue()
            DispatchQueue.main.async { monitor.refresh(force: true) }
        }, &created)
        guard err == .success, let created else { return }
        let element = AXUIElementCreateApplication(pid)
        let notes = [
            kAXFocusedWindowChangedNotification,
            kAXWindowMovedNotification,
            kAXWindowResizedNotification,
            kAXWindowMiniaturizedNotification,
            kAXWindowDeminiaturizedNotification,
        ]
        for note in notes {
            AXObserverAddNotification(created, element, note as CFString, refcon)
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(created), .commonModes)
        observer = created
        observedPID = pid
    }

    private func clearObserver() {
        if let observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observer = nil
        observedPID = -1
    }
}
