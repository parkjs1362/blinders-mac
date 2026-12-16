public func shadeAlpha(percent: Int) -> Double {
    Double(percent) / 100
}

public func overlayShouldFadeIn(animated: Bool, effectOn: Bool) -> Bool {
    animated && !effectOn
}

public func windowShouldFade(fadeIn: Bool, alpha: Double, reduceMotion: Bool) -> Bool {
    fadeIn && alpha < 0.01 && !reduceMotion
}

public func overlayShouldFadeOut(animated: Bool, effectOn: Bool, reduceMotion: Bool) -> Bool {
    animated && effectOn && !reduceMotion
}

public func windowShouldFadeOut(fadeOut: Bool, isVisible: Bool, alpha: Double) -> Bool {
    fadeOut && isVisible && alpha > 0.01
}

public struct HideGeneration: Equatable {
    public private(set) var token = 0

    public init() {}

    public mutating func next() -> Int {
        token += 1
        return token
    }

    public func isCurrent(_ token: Int) -> Bool {
        self.token == token
    }
}

public func shouldShowShade(trusted: Bool, percent: Int, paused: Bool, functionKeyDown: Bool) -> Bool {
    trusted && percent > 0 && !paused && !functionKeyDown
}

public func menuShowsActive(trusted: Bool, functionKeyDown: Bool) -> Bool {
    trusted && !functionKeyDown
}

public enum BrightnessReadout: Equatable {
    case off
    case level(Int)
}

public func brightnessReadout(percent: Int) -> BrightnessReadout {
    if percent == 0 { return .off }
    return .level(percent)
}

/// The settings slider stays inside 10...90. Scroll steps can still reach 0 and 100.
public func clampedDarkness(_ value: Int) -> Int {
    min(90, max(10, value))
}

/// Carbon `noErr` is 0. A failed hotkey registration wins over the handler install status.
public func hotkeyRegistrationError(installStatus: Int32, registerStatus: Int32) -> Int32 {
    registerStatus == 0 ? installStatus : registerStatus
}
