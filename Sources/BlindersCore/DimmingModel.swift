import Foundation

public enum PrimaryEffect: Equatable {
    /// Pause ended early. Brightness stays where it was.
    case clearedPause
    /// Not paused, so the on/off state flipped.
    case toggled
}

/// Brightness, pause, and scroll decisions. The app applies them and does not redo this math.
public struct DimmingModel: Equatable {
    public private(set) var percent: Int
    public private(set) var savedPercent: Int
    public private(set) var pauseUntil: Date?
    public private(set) var scrollBucket: Double

    public init(storedPercent: Int?, storedSavedPercent: Int?) {
        let initial = ((storedPercent ?? 50) / 10) * 10
        percent = min(100, max(0, initial))
        let savedInitial = ((storedSavedPercent ?? max(percent, 10)) / 10) * 10
        savedPercent = min(100, max(10, savedInitial))
        pauseUntil = nil
        scrollBucket = 0
    }

    public var isEnabled: Bool {
        percent > 0
    }

    /// Slider value while dimming is on, or the saved value while it is off.
    public var settingsPercent: Int {
        percent == 0 ? savedPercent : percent
    }

    public mutating func primaryAction(now: Date) -> PrimaryEffect {
        if isPaused(now: now) {
            clearPause()
            return .clearedPause
        }
        togglePower()
        return .toggled
    }

    public mutating func togglePower() {
        if percent == 0 {
            percent = savedPercent >= 10 ? savedPercent : 50
        } else {
            savedPercent = percent
            percent = 0
        }
    }

    public mutating func setEnabled(_ on: Bool) {
        if on {
            if percent == 0 {
                percent = savedPercent >= 10 ? savedPercent : 50
            }
        } else if percent > 0 {
            savedPercent = percent
            percent = 0
        }
    }

    public mutating func setPercent(_ value: Int) {
        savedPercent = value
        percent = value
    }

    public mutating func step(delta: Int) {
        let snapped = min(100, max(0, ((percent + delta) / 10) * 10))
        if snapped > 0 { savedPercent = snapped }
        percent = snapped
    }

    public mutating func turnOff() {
        if percent > 0 { savedPercent = percent }
        percent = 0
        pauseUntil = nil
    }

    public mutating func pause(minutes: Int, now: Date) {
        pauseUntil = now.addingTimeInterval(Double(minutes) * 60)
    }

    public mutating func clearPause() {
        pauseUntil = nil
    }

    /// Expired pauses clear themselves. Callers see `false` and a nil deadline.
    public mutating func isPaused(now: Date) -> Bool {
        guard let pauseUntil else { return false }
        if pauseUntil.timeIntervalSince(now) <= 0 {
            self.pauseUntil = nil
            return false
        }
        return true
    }

    public func remainingMinutes(now: Date) -> Int {
        guard let pauseUntil else { return 1 }
        let seconds = max(1, pauseUntil.timeIntervalSince(now))
        return max(1, Int((seconds / 60).rounded(.up)))
    }

    /// Precise scrolling steps by 10 once 8 points accumulate. A clicky wheel steps once per event.
    public mutating func consumeScroll(delta: Double, precise: Bool) -> [Int] {
        if precise {
            scrollBucket += delta
            var steps: [Int] = []
            while scrollBucket >= 8 {
                scrollBucket -= 8
                steps.append(10)
            }
            while scrollBucket <= -8 {
                scrollBucket += 8
                steps.append(-10)
            }
            return steps
        }
        if delta > 0 { return [10] }
        if delta < 0 { return [-10] }
        return []
    }
}
