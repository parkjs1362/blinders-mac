import AppKit
import ApplicationServices
import BlindersCore

// Private, but it is the call that returns a window number with only the
// Accessibility permission. Screen Recording is not required.
@_silgen_name("_AXUIElementGetWindow")
private func axWindowID(_ element: AXUIElement, _ identifier: UnsafeMutablePointer<CGWindowID>) -> AXError

// ponytail: one slot for the process. Split per monitor if two watchers exist.
private let readIssues = IssueLog()
private let observerIssues = IssueLog()
private let callbackIssues = IssueLog()

private func noteMissingAXCallbackTarget() {
    if let line = callbackIssues.record("AX observer callback was missing its target") {
        Log.error(Log.focus, line)
    }
}

func axCodesMatchSDK() -> Bool {
    AXError.success.rawValue == AXCodes.success
        && AXError.failure.rawValue == AXCodes.failure
        && AXError.cannotComplete.rawValue == AXCodes.cannotComplete
        && AXError.apiDisabled.rawValue == AXCodes.apiDisabled
        && AXError.noValue.rawValue == AXCodes.noValue
}

func accessibilityTrusted(prompt: Bool) -> Bool {
    guard prompt else { return AXIsProcessTrusted() }
    let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    let options = [key: true] as CFDictionary
    return AXIsProcessTrustedWithOptions(options)
}

private func axElement(_ value: CFTypeRef) -> AXUIElement? {
    guard CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
    return (value as! AXUIElement)
}

private func axValue(_ value: CFTypeRef) -> AXValue? {
    guard CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
    return (value as! AXValue)
}

private func logFocus(_ line: String?, isError: Bool) {
    guard let line = readIssues.record(line) else { return }
    if isError {
        Log.error(Log.focus, line)
    } else {
        Log.info(Log.focus, line)
    }
}

func readFront() -> FrontInfo {
    guard let app = NSWorkspace.shared.frontmostApplication else {
        logFocus("frontmost application missing", isError: false)
        return FrontInfo(bundleID: nil, windowID: nil, frame: nil)
    }
    let bundleID = app.bundleIdentifier
    let element = AXUIElementCreateApplication(app.processIdentifier)
    var ref: CFTypeRef?
    let status = AXUIElementCopyAttributeValue(element, kAXFocusedWindowAttribute as CFString, &ref)
    if let report = axAttributeReport(code: status.rawValue) {
        switch report {
        case .empty:
            logFocus("focused window empty (\(status.rawValue))", isError: false)
        case .error(let code):
            logFocus("focused window failed (\(code))", isError: true)
        }
        return FrontInfo(bundleID: bundleID, windowID: nil, frame: nil)
    }
    guard let ref else {
        logFocus("focused window empty (no value)", isError: false)
        return FrontInfo(bundleID: bundleID, windowID: nil, frame: nil)
    }
    guard let window = axElement(ref) else {
        logFocus("focused window attribute had an unexpected type", isError: true)
        return FrontInfo(bundleID: bundleID, windowID: nil, frame: nil)
    }
    var wid: CGWindowID = 0
    let idStatus = axWindowID(window, &wid)
    let windowID = acceptedWindowID(status: idStatus.rawValue, windowID: wid)
    let frame = axFrame(window).map { roundRect(appKitFrame(fromAX: $0)) }
    if windowID == nil {
        let empty = idStatus == .success || idStatus == .noValue || idStatus == .cannotComplete
        logFocus("window id unavailable (\(idStatus.rawValue))", isError: !empty)
    } else if frame == nil {
        logFocus("window frame unavailable", isError: false)
    } else {
        logFocus(nil, isError: false)
    }
    return FrontInfo(bundleID: bundleID, windowID: windowID, frame: frame)
}

func coveredDisplayID(frame: CGRect?) -> CGDirectDisplayID? {
    coveredDisplayID(
        frame: frame,
        displays: NSScreen.screens.map { DisplayBounds(id: $0.displayID, frame: $0.frame) }
    )
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        return (deviceDescription[key] as? NSNumber)?.uint32Value ?? 0
    }
}

private func axFrame(_ element: AXUIElement) -> CGRect? {
    var positionRef: CFTypeRef?
    var sizeRef: CFTypeRef?
    let positionStatus = AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &positionRef)
    let sizeStatus = AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeRef)
    guard positionStatus == .success, sizeStatus == .success,
          let positionRef, let sizeRef,
          let positionValue = axValue(positionRef),
          let sizeValue = axValue(sizeRef) else { return nil }
    var position = CGPoint.zero
    var size = CGSize.zero
    guard AXValueGetValue(positionValue, .cgPoint, &position),
          AXValueGetValue(sizeValue, .cgSize, &size) else { return nil }
    let rect = CGRect(origin: position, size: size)
    guard isAcceptedWindowFrame(rect) else { return nil }
    return rect
}

private func appKitFrame(fromAX ax: CGRect) -> CGRect {
    let primary = NSScreen.screens.first { $0.frame.origin == .zero && isUsableFrame($0.frame) }
        ?? NSScreen.screens.first { isUsableFrame($0.frame) }
    let height = primary?.frame.height ?? ax.height
    return CGRect(x: ax.origin.x, y: height - ax.origin.y - ax.height, width: ax.width, height: ax.height)
}

private func roundRect(_ rect: CGRect) -> CGRect {
    CGRect(
        x: rect.origin.x.rounded(),
        y: rect.origin.y.rounded(),
        width: rect.width.rounded(),
        height: rect.height.rounded()
    )
}

final class FocusMonitor {
    var onChange: () -> Void = {}
    private(set) var info = FrontInfo(bundleID: nil, windowID: nil, frame: nil)
    private var observer: AXObserver?
    private var observedPID: pid_t = -1
    private var timer: Timer?
    private var ticks = 0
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
        ticks += 1
        refresh(force: ticks % 4 == 0)
    }

    private func refresh(force: Bool) {
        if let app = NSWorkspace.shared.frontmostApplication {
            watch(pid: app.processIdentifier)
        }
        let next = readFront()
        if force || next != last {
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
            guard let ref else {
                noteMissingAXCallbackTarget()
                return
            }
            let monitor = Unmanaged<FocusMonitor>.fromOpaque(ref).takeUnretainedValue()
            DispatchQueue.main.async { monitor.refresh(force: true) }
        }, &created)
        guard err == .success, let created else {
            if let line = observerIssues.record("AX observer failed (\(err.rawValue))") {
                Log.error(Log.focus, line)
            }
            return
        }
        let element = AXUIElementCreateApplication(pid)
        let notes = [
            kAXFocusedWindowChangedNotification,
            kAXWindowMovedNotification,
            kAXWindowResizedNotification,
            kAXWindowMiniaturizedNotification,
            kAXWindowDeminiaturizedNotification,
        ]
        var failed = 0
        var lastCode = AXError.success
        for note in notes {
            let status = AXObserverAddNotification(created, element, note as CFString, refcon)
            if status != .success {
                failed += 1
                lastCode = status
            }
        }
        if failed > 0 {
            if let line = observerIssues.record("AX notifications failed: \(failed) code \(lastCode.rawValue)") {
                Log.error(Log.focus, line)
            }
        } else {
            _ = observerIssues.record(nil)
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
