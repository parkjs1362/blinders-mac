public enum DimTarget: Equatable, CustomStringConvertible {
    case behind(UInt32)
    case coverAll
    case hidden

    public var description: String {
        switch self {
        case .behind(let id):
            return "behind(\(id))"
        case .coverAll:
            return "coverAll"
        case .hidden:
            return "hidden"
        }
    }
}

public struct DimTargetCheck: Equatable {
    public var bundleID: String?
    public var windowID: UInt32?
    public var expected: DimTarget

    public init(bundleID: String?, windowID: UInt32?, expected: DimTarget) {
        self.bundleID = bundleID
        self.windowID = windowID
        self.expected = expected
    }
}

/// Cases the app asserts on launch. A focused window wins over the Finder rule.
public let dimTargetSelfCheckCases: [DimTargetCheck] = [
    DimTargetCheck(bundleID: "com.apple.Safari", windowID: 5, expected: .behind(5)),
    DimTargetCheck(bundleID: "com.apple.finder", windowID: nil, expected: .hidden),
    DimTargetCheck(bundleID: "com.apple.finder", windowID: 0, expected: .hidden),
    DimTargetCheck(bundleID: "com.google.Chrome", windowID: nil, expected: .coverAll),
    DimTargetCheck(bundleID: nil, windowID: nil, expected: .coverAll),
]

public func dimTarget(bundleID: String?, windowID: UInt32?) -> DimTarget {
    if let windowID, windowID != 0 {
        return .behind(windowID)
    }
    if bundleID == "com.apple.finder" {
        return .hidden
    }
    return .coverAll
}

public func runDimTargetSelfCheck(cases: [DimTargetCheck] = dimTargetSelfCheckCases) -> Bool {
    for item in cases where dimTarget(bundleID: item.bundleID, windowID: item.windowID) != item.expected {
        return false
    }
    return true
}

/// A window number of 0 is not a window. A failed copy is not a window either.
public func resolvedWindowID(copySucceeded: Bool, rawID: UInt32) -> UInt32? {
    copySucceeded && rawID != 0 ? rawID : nil
}
