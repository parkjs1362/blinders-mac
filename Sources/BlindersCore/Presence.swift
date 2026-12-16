public struct PresenceState: Equatable {
    public var menuBar: Bool
    public var dock: Bool
    /// True only when both stored values were explicitly false, so the repair is written back.
    public var shouldStoreRepair: Bool

    public init(storedMenuBar: Bool?, storedDock: Bool?) {
        var menuBarOn = storedMenuBar ?? true
        var dockOn = storedDock ?? true
        if !menuBarOn && !dockOn {
            menuBarOn = true
            dockOn = true
        }
        menuBar = menuBarOn
        dock = dockOn
        shouldStoreRepair = storedMenuBar == false && storedDock == false
    }
}

public enum PresenceUpdate: Equatable {
    case applied(menuBar: Bool, dock: Bool)
    case rejected
}

public func updateMenuBar(turningOn: Bool, menuBar: Bool, dock: Bool) -> PresenceUpdate {
    guard turningOn || dock else { return .rejected }
    return .applied(menuBar: turningOn, dock: dock)
}

public func updateDock(turningOn: Bool, menuBar: Bool, dock: Bool) -> PresenceUpdate {
    guard turningOn || menuBar else { return .rejected }
    return .applied(menuBar: menuBar, dock: turningOn)
}

public func hasOtherInstance(processIDs: [Int32], current: Int32) -> Bool {
    processIDs.contains { $0 != current }
}
