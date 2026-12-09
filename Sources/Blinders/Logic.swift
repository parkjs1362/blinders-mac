import CoreGraphics

// Shade rules with no AppKit, so tests never touch Accessibility or the window server.

func languageCode(preferredFirst: String?) -> String {
    let lang = preferredFirst?.lowercased() ?? "en"
    if lang.hasPrefix("ko") { return "ko" }
    if lang.hasPrefix("ja") { return "ja" }
    if lang.hasPrefix("zh") { return "zh" }
    if lang.hasPrefix("es") { return "es" }
    if lang.hasPrefix("de") { return "de" }
    if lang.hasPrefix("fr") { return "fr" }
    return "en"
}

/// Integer division truncates toward zero, so 95 becomes 90 and negatives collapse at the clamp.
func snappedTenths(_ value: Int) -> Int {
    (value / 10) * 10
}

func initialPercent(stored: Int?) -> Int {
    min(100, max(0, snappedTenths(stored ?? 50)))
}

func initialSavedPercent(stored: Int?, percent: Int) -> Int {
    min(100, max(10, snappedTenths(stored ?? max(percent, 10))))
}

func steppedPercent(percent: Int, delta: Int) -> Int {
    min(100, max(0, snappedTenths(percent + delta)))
}

func darknessSliderValue(_ percent: Int) -> Int {
    min(90, max(10, percent))
}

func percentWhenEnabled(savedPercent: Int) -> Int {
    savedPercent >= 10 ? savedPercent : 50
}

func presenceFlags(menuBarStored: Bool?, dockStored: Bool?) -> (menuBar: Bool, dock: Bool) {
    var menuBarOn = menuBarStored ?? true
    var dockOn = dockStored ?? true
    if !menuBarOn && !dockOn {
        menuBarOn = true
        dockOn = true
    }
    return (menuBarOn, dockOn)
}

/// True only when the overlap is strictly more than `threshold` of the display. 0.9 does not qualify.
func coversMostOfDisplay(window: CGRect, display: CGRect, threshold: CGFloat = 0.9) -> Bool {
    let overlap = display.intersection(window)
    if overlap.isNull || overlap.isEmpty { return false }
    let ratio = (overlap.width * overlap.height) / (display.width * display.height)
    return ratio > threshold
}

func firstCoveredDisplayIndex(window: CGRect, displays: [CGRect], threshold: CGFloat = 0.9) -> Int? {
    for (index, display) in displays.enumerated() {
        if coversMostOfDisplay(window: window, display: display, threshold: threshold) {
            return index
        }
    }
    return nil
}

func remainingPauseMinutes(secondsRemaining: Double?) -> Int {
    guard let secondsRemaining else { return 1 }
    let seconds = max(1, secondsRemaining)
    return max(1, Int((seconds / 60).rounded(.up)))
}

func shadeAlpha(percent: Int) -> CGFloat {
    CGFloat(percent) / 100
}

func shouldDim(trusted: Bool, percent: Int, paused: Bool, functionKeyDown: Bool) -> Bool {
    trusted && percent > 0 && !paused && !functionKeyDown
}

func isDrawableWindowSize(width: CGFloat, height: CGFloat) -> Bool {
    width >= 2 && height >= 2
}

func flippedAppKitFrame(ax: CGRect, primaryHeight: CGFloat) -> CGRect {
    CGRect(
        x: ax.origin.x,
        y: primaryHeight - ax.origin.y - ax.height,
        width: ax.width,
        height: ax.height
    )
}

func roundRect(_ rect: CGRect) -> CGRect {
    CGRect(
        x: rect.origin.x.rounded(),
        y: rect.origin.y.rounded(),
        width: rect.width.rounded(),
        height: rect.height.rounded()
    )
}
