import AppKit

func shadeAlpha(percent: Int) -> CGFloat {
    CGFloat(percent) / 100
}

func shadeFadeRequested(animated: Bool, effectOn: Bool) -> Bool {
    animated && !effectOn
}

enum BehindShade: Equatable {
    case clear
    case below(CGWindowID)
}

func behindShade(displayID: CGDirectDisplayID, covered: CGDirectDisplayID?, windowID: CGWindowID) -> BehindShade {
    if displayID == covered { return .clear }
    return .below(windowID)
}

func shouldFadeShadeIn(fadeIn: Bool, alpha: CGFloat, reduceMotion: Bool) -> Bool {
    fadeIn && alpha < 0.01 && !reduceMotion
}

func shouldFadeShadeOut(animated: Bool, effectOn: Bool, reduceMotion: Bool, isVisible: Bool, alpha: CGFloat) -> Bool {
    animated && effectOn && !reduceMotion && isVisible && alpha > 0.01
}

func isUsableDisplay(_ id: CGDirectDisplayID) -> Bool {
    id != 0
}

func shadeDisplaysToRemove(existing: Set<CGDirectDisplayID>, current: Set<CGDirectDisplayID>) -> Set<CGDirectDisplayID> {
    existing.subtracting(current)
}

enum ExistingShade: Equatable {
    case absent
    case frame(CGRect)
}

enum ShadeScreenAction: Equatable {
    case create
    case resize(CGRect)
    case keep
}

func shadeScreenAction(existing: ExistingShade, screenFrame: CGRect) -> ShadeScreenAction {
    switch existing {
    case .absent:
        return .create
    case .frame(let frame) where frame != screenFrame:
        return .resize(screenFrame)
    case .frame:
        return .keep
    }
}

final class ShadeWindow: NSWindow {
    let displayID: CGDirectDisplayID

    init(screen: NSScreen) {
        displayID = screen.displayID
        super.init(
            contentRect: screen.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        level = .normal
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        ignoresMouseEvents = true
        isOpaque = false
        backgroundColor = .black
        hasShadow = false
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        isMovable = false
        isRestorable = false
        animationBehavior = .none
        sharingType = .none
        alphaValue = 0
        contentView?.wantsLayer = true
        contentView?.layer?.backgroundColor = NSColor.black.cgColor
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class Overlay {
    private var windows: [CGDirectDisplayID: ShadeWindow] = [:]
    private var effectOn = false
    private var hideToken = 0

    func apply(target: DimTarget, percent: Int, covered: CGDirectDisplayID?, animated: Bool) {
        syncScreens()
        let alpha = shadeAlpha(percent: percent)
        switch target {
        case .hidden:
            hideAll(animated: animated)
        case .behind(let id):
            let fade = shadeFadeRequested(animated: animated, effectOn: effectOn)
            for window in windows.values {
                switch behindShade(displayID: window.displayID, covered: covered, windowID: id) {
                case .clear:
                    window.alphaValue = 0
                    window.orderOut(nil)
                case .below(let windowID):
                    order(window, below: windowID, alpha: alpha, fadeIn: fade)
                }
            }
            effectOn = true
        case .coverAll:
            let fade = shadeFadeRequested(animated: animated, effectOn: effectOn)
            for window in windows.values {
                orderFront(window, alpha: alpha, fadeIn: fade)
            }
            effectOn = true
        }
    }

    private func order(_ window: ShadeWindow, below id: CGWindowID, alpha: CGFloat, fadeIn: Bool) {
        window.level = .normal
        let fade = shouldFadeShadeIn(fadeIn: fadeIn, alpha: window.alphaValue, reduceMotion: reduceMotion)
        if fade { window.alphaValue = 0 }
        window.order(.below, relativeTo: Int(id))
        if fade {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                window.animator().alphaValue = alpha
            }
        } else {
            window.alphaValue = alpha
        }
    }

    private func orderFront(_ window: ShadeWindow, alpha: CGFloat, fadeIn: Bool) {
        window.level = .normal
        let fade = shouldFadeShadeIn(fadeIn: fadeIn, alpha: window.alphaValue, reduceMotion: reduceMotion)
        if fade { window.alphaValue = 0 }
        window.orderFrontRegardless()
        if fade {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                window.animator().alphaValue = alpha
            }
        } else {
            window.alphaValue = alpha
        }
    }

    private func hideAll(animated: Bool) {
        hideToken += 1
        let token = hideToken
        for window in windows.values {
            if shouldFadeShadeOut(
                animated: animated,
                effectOn: effectOn,
                reduceMotion: reduceMotion,
                isVisible: window.isVisible,
                alpha: window.alphaValue
            ) {
                NSAnimationContext.runAnimationGroup({ context in
                    context.duration = 0.2
                    window.animator().alphaValue = 0
                }, completionHandler: {
                    DispatchQueue.main.async {
                        guard self.hideToken == token else { return }
                        window.orderOut(nil)
                    }
                })
            } else {
                window.alphaValue = 0
                window.orderOut(nil)
            }
        }
        effectOn = false
    }

    private var reduceMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    private func syncScreens() {
        let screens = NSScreen.screens.filter { isUsableDisplay($0.displayID) }
        let remove = shadeDisplaysToRemove(
            existing: Set(windows.keys),
            current: Set(screens.map(\.displayID))
        )
        for id in windows.keys where remove.contains(id) {
            windows[id]?.orderOut(nil)
            windows.removeValue(forKey: id)
        }
        for screen in screens {
            let existing: ExistingShade
            if let window = windows[screen.displayID] {
                existing = .frame(window.frame)
            } else {
                existing = .absent
            }
            switch shadeScreenAction(existing: existing, screenFrame: screen.frame) {
            case .create:
                windows[screen.displayID] = ShadeWindow(screen: screen)
            case .resize(let frame):
                windows[screen.displayID]?.setFrame(frame, display: true)
            case .keep:
                break
            }
        }
    }
}
