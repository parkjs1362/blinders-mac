public struct FrontInfo: Equatable {
    public var bundleID: String?
    public var windowID: UInt32?
    public var frame: BlindersRect?

    public init(bundleID: String?, windowID: UInt32?, frame: BlindersRect?) {
        self.bundleID = bundleID
        self.windowID = windowID
        self.frame = frame
    }
}

public func shouldPublishFront(force: Bool, next: FrontInfo, last: FrontInfo) -> Bool {
    force || next != last
}

/// The timer polls twice a second. Every fourth poll publishes even when the front window looks unchanged.
public struct PollScheduler: Equatable {
    public private(set) var ticks = 0

    public init() {}

    public mutating func poll() -> Bool {
        ticks += 1
        return ticks % 4 == 0
    }
}
