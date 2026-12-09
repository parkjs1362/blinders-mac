import CoreGraphics
import Foundation

// AXError values from the SDK. The app binary checks these against AXError in --self-check
// so this file can stay free of Accessibility calls.
public enum AXCodes {
    public static let success: Int32 = 0
    public static let failure: Int32 = -25200
    public static let cannotComplete: Int32 = -25204
    public static let apiDisabled: Int32 = -25211
    public static let noValue: Int32 = -25212
}

public enum AXReport: Equatable {
    case empty
    case error(code: Int32)
}

public enum DimTarget: Equatable, CustomStringConvertible {
    case behind(CGWindowID)
    case coverAll
    case hidden

    public var description: String {
        switch self {
        case .behind(let id): return "behind(\(id))"
        case .coverAll: return "coverAll"
        case .hidden: return "hidden"
        }
    }
}

public struct FrontInfo: Equatable {
    public var bundleID: String?
    public var windowID: CGWindowID?
    public var frame: CGRect?

    public init(bundleID: String?, windowID: CGWindowID?, frame: CGRect?) {
        self.bundleID = bundleID
        self.windowID = windowID
        self.frame = frame
    }
}

public struct DisplayBounds: Equatable {
    public var id: CGDirectDisplayID
    public var frame: CGRect

    public init(id: CGDirectDisplayID, frame: CGRect) {
        self.id = id
        self.frame = frame
    }
}

public struct Presence: Equatable {
    public var menuBar: Bool
    public var dock: Bool
    public var repairedBothOff: Bool
}

public enum PreferenceRead<Value: Equatable>: Equatable {
    case missing
    case value(Value)
    case invalid

    public var value: Value? {
        if case .value(let stored) = self { return stored }
        return nil
    }
}

/// Logs only when the message changes. Passing nil clears it so the next failure is logged again.
/// ponytail: one slot per logger. Split keys if two independent faults must both stay visible.
public final class IssueLog {
    private var last = ""

    public init() {}

    public func record(_ message: String?) -> String? {
        let key = message ?? ""
        guard key != last else { return nil }
        last = key
        return message
    }
}

public func languageCode(preferred: String?) -> String {
    let lang = preferred?.lowercased() ?? "en"
    for prefix in ["ko", "ja", "zh", "es", "de", "fr"] where lang.hasPrefix(prefix) {
        return prefix
    }
    return "en"
}

public func copyString(code: String, strings: [String: String]) -> String {
    strings[code] ?? strings["en"] ?? ""
}

public func nonemptyMessage(_ text: String) -> String? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : trimmed
}

public func dimTarget(bundleID: String?, windowID: CGWindowID?) -> DimTarget {
    if let windowID, windowID != 0 {
        return .behind(windowID)
    }
    if bundleID == "com.apple.finder" {
        return .hidden
    }
    return .coverAll
}

public func runDimTargetSelfCheck() -> Bool {
    let cases: [(String?, CGWindowID?, DimTarget)] = [
        ("com.apple.Safari", 5, .behind(5)),
        ("com.apple.finder", 5, .behind(5)),
        ("com.apple.finder", nil, .hidden),
        ("com.apple.finder", 0, .hidden),
        ("com.google.Chrome", nil, .coverAll),
        ("com.google.Chrome", 0, .coverAll),
        (nil, nil, .coverAll),
        (nil, 0, .coverAll),
        ("", 9, .behind(9)),
    ]
    for (bundle, wid, expected) in cases where dimTarget(bundleID: bundle, windowID: wid) != expected {
        return false
    }
    return true
}

public func intPreference(_ value: Any?) -> PreferenceRead<Int> {
    if value == nil { return .missing }
    if let number = value as? Int { return .value(number) }
    return .invalid
}

public func boolPreference(_ value: Any?) -> PreferenceRead<Bool> {
    if value == nil { return .missing }
    if let flag = value as? Bool { return .value(flag) }
    return .invalid
}

public func normalizePercent(_ stored: Int?) -> (value: Int, adjusted: Bool) {
    let initial = ((stored ?? 50) / 10) * 10
    let value = min(100, max(0, initial))
    return (value, stored != nil && stored != value)
}

public func normalizeSavedPercent(_ stored: Int?, percent: Int) -> (value: Int, adjusted: Bool) {
    let base = stored ?? max(percent, 10)
    let snapped = (base / 10) * 10
    let value = min(100, max(10, snapped))
    return (value, stored != nil && stored != value)
}

public func resolvePresence(menuBar: Bool?, dock: Bool?) -> Presence {
    let menu = menuBar ?? true
    let dock = dock ?? true
    if !menu && !dock {
        return Presence(menuBar: true, dock: true, repairedBothOff: true)
    }
    return Presence(menuBar: menu, dock: dock, repairedBothOff: false)
}

public func shadeAlpha(percent: Int) -> Double {
    Double(min(100, max(0, percent))) / 100
}

public func pageIndex(_ raw: Int, count: Int) -> Int? {
    guard count > 0, raw >= 0, raw < count else { return nil }
    return raw
}

public func pauseDeadline(minutes: Int, now: Date) -> Date? {
    guard minutes > 0 else { return nil }
    let seconds = TimeInterval(minutes) * 60
    guard seconds.isFinite else { return nil }
    return now.addingTimeInterval(seconds)
}

public func pauseIsActive(until deadline: Date?, now: Date) -> Bool {
    guard let deadline else { return false }
    return deadline.timeIntervalSince(now) > 0
}

public func remainingPauseMinutes(until deadline: Date, now: Date) -> Int {
    let seconds = deadline.timeIntervalSince(now)
    guard seconds.isFinite else { return seconds > 0 ? Int.max : 1 }
    let minutes = (max(1, seconds) / 60).rounded(.up)
    guard minutes <= Double(Int.max) else { return Int.max }
    return max(1, Int(minutes))
}

public func hotkeyStatus(install: Int32, register: Int32) -> Int32 {
    register == 0 ? install : register
}

public func axAttributeReport(code: Int32) -> AXReport? {
    if code == AXCodes.success { return nil }
    if code == AXCodes.noValue || code == AXCodes.cannotComplete {
        return .empty
    }
    return .error(code: code)
}

public func acceptedWindowID(status: Int32, windowID: UInt32) -> UInt32? {
    guard status == AXCodes.success, windowID != 0 else { return nil }
    return windowID
}

public func isUsableFrame(_ rect: CGRect) -> Bool {
    rect.origin.x.isFinite && rect.origin.y.isFinite
        && rect.size.width.isFinite && rect.size.height.isFinite
        && rect.size.width > 0 && rect.size.height > 0
}

public func isAcceptedWindowFrame(_ rect: CGRect) -> Bool {
    isUsableFrame(rect) && rect.size.width >= 2 && rect.size.height >= 2
}

public func coveredDisplayID(frame: CGRect?, displays: [DisplayBounds]) -> CGDirectDisplayID? {
    guard let frame, isUsableFrame(frame) else { return nil }
    for display in displays {
        guard isUsableFrame(display.frame) else { continue }
        let overlap = display.frame.intersection(frame)
        if overlap.isNull || overlap.isEmpty { continue }
        let area = display.frame.width * display.frame.height
        guard area.isFinite, area > 0 else { continue }
        let ratio = (overlap.width * overlap.height) / area
        if ratio > 0.9 {
            return display.id
        }
    }
    return nil
}
