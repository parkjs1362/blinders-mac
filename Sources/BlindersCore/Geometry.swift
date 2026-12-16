public struct BlindersRect: Equatable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public func intersection(_ other: BlindersRect) -> BlindersRect? {
        let x1 = max(minX(self), minX(other))
        let x2 = min(maxX(self), maxX(other))
        let y1 = max(minY(self), minY(other))
        let y2 = min(maxY(self), maxY(other))
        if x2 <= x1 || y2 <= y1 { return nil }
        return BlindersRect(x: x1, y: y1, width: x2 - x1, height: y2 - y1)
    }
}

public struct DisplayBounds: Equatable {
    public var id: UInt32
    public var frame: BlindersRect

    public init(id: UInt32, frame: BlindersRect) {
        self.id = id
        self.frame = frame
    }
}

public struct ScreenOrigin: Equatable {
    public var x: Double
    public var y: Double
    public var height: Double

    public init(x: Double, y: Double, height: Double) {
        self.x = x
        self.y = y
        self.height = height
    }
}

/// The first display whose overlap is more than 90% of that display stays bright.
public func coveredDisplay(frame: BlindersRect?, screens: [DisplayBounds]) -> UInt32? {
    guard let frame else { return nil }
    for screen in screens {
        guard let overlap = frame.intersection(screen.frame) else { continue }
        let ratio = (overlap.width * overlap.height) / (screen.frame.width * screen.frame.height)
        if ratio > 0.9 {
            return screen.id
        }
    }
    return nil
}

/// Accessibility frames are top-left, y down. AppKit frames are bottom-left of the primary display, y up.
public func convertedWindowFrame(
    axX: Double,
    axY: Double,
    axWidth: Double,
    axHeight: Double,
    screens: [ScreenOrigin]
) -> BlindersRect? {
    guard axWidth >= 2, axHeight >= 2 else { return nil }
    let primaryHeight = screens.first(where: { $0.x == 0 && $0.y == 0 })?.height
        ?? screens.first?.height
        ?? axHeight
    return BlindersRect(
        x: axX.rounded(),
        y: (primaryHeight - axY - axHeight).rounded(),
        width: axWidth.rounded(),
        height: axHeight.rounded()
    )
}

private func minX(_ rect: BlindersRect) -> Double {
    rect.x + min(rect.width, 0)
}

private func maxX(_ rect: BlindersRect) -> Double {
    rect.x + max(rect.width, 0)
}

private func minY(_ rect: BlindersRect) -> Double {
    rect.y + min(rect.height, 0)
}

private func maxY(_ rect: BlindersRect) -> Double {
    rect.y + max(rect.height, 0)
}
