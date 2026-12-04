import AppKit
import IOKit.ps

/// Keeps one wallpaper window per display, and runs the animation only
/// while it can be seen and nothing asks it to stop.
final class WallpaperController {
    /// Reasons the animation is stopped. It runs only when there are none.
    enum Blocker: Hashable {
        case user, battery, displaySleep, locked, screenSaver, sessionInactive
    }

    private let engine: Engine
    private let settings: Settings
    private var windows: [WallpaperWindow] = []
    private var blockers: Set<Blocker> = []
    private var tokens: [(NotificationCenter, NSObjectProtocol)] = []
    private var powerSource: CFRunLoopSource?
    private var rebuildPending = false
    /// Called whenever what the wallpaper looks like may have changed.
    var onLookChange: (() -> Void)?

    init(engine: Engine, settings: Settings) {
        self.engine = engine
        self.settings = settings
        if settings.paused { blockers.insert(.user) }
        observeSystem()
        observePower()
        rebuildWindows()
        refreshBattery()
        apply()
    }

    deinit {
        tokens.forEach { center, token in center.removeObserver(token) }
        if let powerSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), powerSource, .defaultMode) }
    }

    // MARK: State

    var isRunning: Bool { blockers.isEmpty }
    var isUserPaused: Bool { blockers.contains(.user) }

    /// Why the animation is stopped, if not by the user; for the menu.
    var systemPauseReason: String? {
        if blockers.contains(.battery) { return "Paused on battery power" }
        return nil
    }

    func setUserPaused(_ paused: Bool) {
        settings.paused = paused
        set(.user, paused)
    }

    private func set(_ blocker: Blocker, _ on: Bool) {
        let changed = on ? blockers.insert(blocker).inserted : blockers.remove(blocker) != nil
        if changed { updatePlayback() }
    }

    /// Applies the current settings to every display.
    func apply() {
        refreshBattery()
        let lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        let fps = lowPower ? min(settings.fps, 15) : settings.fps
        let placements = Self.placements(for: windows.map(\.frame), mode: settings.patternMode)
        for (window, placement) in zip(windows, placements) {
            let view = window.wallpaperView
            view.fps = fps
            view.sharp = settings.sharp
            view.maxPixelsPerPoint = engine.style.maxPixelsPerPoint
            view.placement = placement
        }
        applyText()
        updatePlayback()
        redrawStill()
        onLookChange?()
    }

    /// Shows the text settings on every display.
    func applyText() {
        let style = settings.textStyle
        let mainID = NSScreen.screens.first?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
        for window in windows {
            window.textView.style = style
            window.textView.palette = engine.targetPalette
            window.textView.showsOnThisDisplay = style.displays == .all || window.screenID == mainID
        }
        onLookChange?()
    }

    /// The placement a display's wallpaper uses, and whether it shows text.
    func wallpaperInfo(for screen: NSScreen) -> (Placement, Bool)? {
        let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
        guard let window = windows.first(where: { $0.screenID == id }) else { return nil }
        return (window.wallpaperView.placement, window.textView.showsOnThisDisplay)
    }

    /// Where each display sits on the pattern's canvas. Frames are in
    /// global screen coordinates (points, y up).
    static func placements(for frames: [CGRect], mode: PatternMode) -> [Placement] {
        switch mode {
        case .same:
            return frames.map { Placement(canvas: $0.size) }
        case .independent:
            return frames.enumerated().map { Placement(canvas: $1.size, seed: $0) }
        case .span:
            let union = frames.reduce(CGRect.null) { $0.union($1) }
            return frames.map {
                Placement(canvas: union.size, offset: CGPoint(x: $0.minX - union.minX, y: $0.minY - union.minY))
            }
        }
    }

    /// Changes the palette, blending to it when the animation is running.
    func setPalette(_ palette: Palette) {
        engine.setPalette(palette, animated: isRunning)
        applyText() // also reports the change
        redrawStill()
    }

    private func updatePlayback() {
        engine.setRunning(isRunning)
        for window in windows {
            let visible = window.occlusionState.contains(.visible)
            window.wallpaperView.isPaused = !(isRunning && visible)
        }
    }

    /// Stopped views keep their last frame; redraw them after a change.
    private func redrawStill() {
        for window in windows where window.wallpaperView.isPaused {
            window.wallpaperView.redrawIfPaused()
        }
    }

    // MARK: Displays

    private func rebuildWindows() {
        for window in windows {
            NotificationCenter.default.removeObserver(self, name: NSWindow.didChangeOcclusionStateNotification, object: window)
            window.orderOut(nil)
            window.close()
        }
        windows = NSScreen.screens.map { screen in
            let window = WallpaperWindow(screen: screen, engine: engine)
            NotificationCenter.default.addObserver(
                self, selector: #selector(occlusionChanged),
                name: NSWindow.didChangeOcclusionStateNotification, object: window)
            window.orderFrontRegardless()
            return window
        }
    }

    @objc private func occlusionChanged(_ note: Notification) {
        updatePlayback()
    }

    /// Display changes tend to arrive in bursts; rebuild once they settle.
    private func scheduleRebuild() {
        guard !rebuildPending else { return }
        rebuildPending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self else { return }
            rebuildPending = false
            rebuildWindows()
            apply()
        }
    }

    // MARK: System events

    private func observeSystem() {
        let workspace = NSWorkspace.shared.notificationCenter
        let distributed = DistributedNotificationCenter.default()

        observe(NotificationCenter.default, NSApplication.didChangeScreenParametersNotification) { $0.scheduleRebuild() }
        observe(workspace, NSWorkspace.screensDidSleepNotification) { $0.set(.displaySleep, true) }
        observe(workspace, NSWorkspace.screensDidWakeNotification) { $0.set(.displaySleep, false) }
        observe(workspace, NSWorkspace.willSleepNotification) { $0.set(.displaySleep, true) }
        observe(workspace, NSWorkspace.didWakeNotification) { $0.set(.displaySleep, false) }
        observe(workspace, NSWorkspace.sessionDidResignActiveNotification) { $0.set(.sessionInactive, true) }
        observe(workspace, NSWorkspace.sessionDidBecomeActiveNotification) { $0.set(.sessionInactive, false) }
        observe(distributed, Notification.Name("com.apple.screenIsLocked")) { $0.set(.locked, true) }
        observe(distributed, Notification.Name("com.apple.screenIsUnlocked")) { $0.set(.locked, false) }
        observe(distributed, Notification.Name("com.apple.screensaver.didstart")) { $0.set(.screenSaver, true) }
        observe(distributed, Notification.Name("com.apple.screensaver.didstop")) { $0.set(.screenSaver, false) }
        observe(NotificationCenter.default, .NSProcessInfoPowerStateDidChange) { $0.apply() }
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name, _ handler: @escaping (WallpaperController) -> Void) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            if let self { handler(self) }
        }
        tokens.append((center, token))
    }

    private func observePower() {
        let context = Unmanaged.passUnretained(self).toOpaque()
        guard let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            Unmanaged<WallpaperController>.fromOpaque(context).takeUnretainedValue().refreshBattery()
        }, context)?.takeRetainedValue() else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
        powerSource = source
    }

    private func refreshBattery() {
        set(.battery, settings.pauseOnBattery && Self.isOnBattery())
    }

    static func isOnBattery() -> Bool {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let type = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() else { return false }
        return (type as String) == kIOPSBatteryPowerValue
    }
}
