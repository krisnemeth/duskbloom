import AppKit
import ServiceManagement
import UniformTypeIdentifiers

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = Settings()
    private var engine: Engine!
    private var controller: WallpaperController!
    private var statusItem: NSStatusItem!
    private var seasonTimer: Timer?
    private var systemWallpaper: SystemWallpaperSync!
    private var shownPresetID = ""
    private lazy var textWindow = TextSettingsWindowController(
        model: TextSettingsModel(style: settings.textStyle) { [weak self] style in
            self?.settings.textStyle = style
            self?.controller.applyText()
        })

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            engine = try Engine()
        } catch {
            let alert = NSAlert()
            alert.messageText = "Lull can't start"
            alert.informativeText = error.localizedDescription
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        engine.speed = settings.speed
        let preset = Presets.resolve(settings.presetID)
        shownPresetID = preset.id
        engine.setPalette(preset.palette, animated: false)
        controller = WallpaperController(engine: engine, settings: settings)
        systemWallpaper = SystemWallpaperSync(engine: engine, settings: settings, controller: controller)
        controller.onLookChange = { [weak self] in self?.systemWallpaper.schedule() }
        systemWallpaper.schedule()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = Self.menuBarIcon()
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        // The seasonal preset changes with the calendar.
        seasonTimer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in
            self?.showSelectedPreset()
        }
    }

    private func showSelectedPreset() {
        let preset = Presets.resolve(settings.presetID)
        guard preset.id != shownPresetID else { return }
        shownPresetID = preset.id
        controller.setPalette(preset.palette)
    }

    /// The orb from the app icon as a menu bar glyph: a ring, with a soft
    /// glow rising through its lower half. A template image, so macOS
    /// tints it for light and dark menu bars.
    static func menuBarIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
            let ring = NSBezierPath(ovalIn: rect.insetBy(dx: 2.25, dy: 2.25))
            ring.lineWidth = 1.3
            NSColor.black.setStroke()
            ring.stroke()
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(ovalIn: rect.insetBy(dx: 4.25, dy: 4.25)).addClip()
            NSGradient(colors: [.black, .black.withAlphaComponent(0.55), .clear],
                       atLocations: [0, 0.3, 0.62], colorSpace: .sRGB)?
                .draw(in: rect.insetBy(dx: 4, dy: 4), angle: 90)
            NSGraphicsContext.restoreGraphicsState()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Lull"
        return image
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        menu.addItem(header("Wallpaper"))
        let season = Season.current()
        let seasonal = Presets.resolve(Presets.seasonalID)
        menu.addItem(presetItem(id: Presets.seasonalID,
                                title: "Seasonal (\(season.rawValue.capitalized))",
                                palette: seasonal.palette))
        for preset in Presets.all {
            menu.addItem(presetItem(id: preset.id, title: preset.name, palette: preset.palette))
        }

        menu.addItem(.separator())
        if let reason = controller.systemPauseReason {
            let item = NSMenuItem(title: reason, action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        }
        menu.addItem(ClosureMenuItem(controller.isUserPaused ? "Resume Animation" : "Pause Animation") { [weak self] in
            guard let self else { return }
            controller.setUserPaused(!controller.isUserPaused)
        })
        menu.addItem(submenu("Speed", options: [("Slow", 0.5), ("Normal", 1.0), ("Fast", 2.0)],
                             current: settings.speed) { [weak self] value in
            self?.settings.speed = value
            self?.engine.speed = value
        })
        menu.addItem(submenu("Frame Rate", options: [("15 fps", 15), ("30 fps", 30), ("60 fps", 60)],
                             current: settings.fps) { [weak self] value in
            self?.settings.fps = value
            self?.controller.apply()
        })
        menu.addItem(submenu("Resolution",
                             options: [("Sharp (Native)", true), ("Efficient (1 Pixel per Point)", false)],
                             current: settings.sharp) { [weak self] value in
            self?.settings.sharp = value
            self?.controller.apply()
        })
        menu.addItem(submenu("Displays", options: PatternMode.allCases.map { ($0.title, $0) },
                             current: settings.patternMode) { [weak self] value in
            self?.settings.patternMode = value
            self?.controller.apply()
        })
        menu.addItem(ClosureMenuItem("Film Grain", state: settings.grain) { [weak self] in
            guard let self else { return }
            settings.grain.toggle()
            controller.apply()
        })

        menu.addItem(.separator())
        menu.addItem(header("Text"))
        menu.addItem(ClosureMenuItem("Show Text", state: settings.textStyle.enabled) { [weak self] in
            guard let self else { return }
            textWindow.model.style.enabled.toggle()
        })
        menu.addItem(ClosureMenuItem("Edit Text…") { [weak self] in self?.textWindow.present() })

        menu.addItem(.separator())
        let match = ClosureMenuItem("Match System Wallpaper", state: settings.matchSystemWallpaper) { [weak self] in
            guard let self else { return }
            settings.matchSystemWallpaper.toggle()
            if settings.matchSystemWallpaper {
                systemWallpaper.schedule()
            } else {
                systemWallpaper.restoreOriginals()
            }
        }
        match.toolTip = "Sets the wallpaper in System Settings to a still of Lull's, so Mission Control, the lock screen and the login window match. Turn off to put your own wallpaper back."
        menu.addItem(match)
        menu.addItem(ClosureMenuItem("Pause on Battery Power", state: settings.pauseOnBattery) { [weak self] in
            guard let self else { return }
            settings.pauseOnBattery.toggle()
            controller.apply()
        })
        menu.addItem(ClosureMenuItem("Open at Login", state: SMAppService.mainApp.status == .enabled) { [weak self] in
            self?.toggleOpenAtLogin()
        })

        menu.addItem(.separator())
        menu.addItem(ClosureMenuItem("Save Still as PNG…") { [weak self] in self?.saveStill() })
        menu.addItem(ClosureMenuItem("About Lull") {
            NSApp.activate(ignoringOtherApps: true)
            NSApp.orderFrontStandardAboutPanel(options: [
                .credits: NSAttributedString(
                    string: "Animated gradient wallpapers.\nShader adapted from Grainient by React Bits.",
                    attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor]),
            ])
        })
        menu.addItem(ClosureMenuItem("Quit Lull", key: "q") { NSApp.terminate(nil) })
    }

    private func header(_ title: String) -> NSMenuItem {
        if #available(macOS 14.0, *) { return .sectionHeader(title: title) }
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func presetItem(id: String, title: String, palette: Palette) -> NSMenuItem {
        let item = ClosureMenuItem(title, state: settings.presetID == id) { [weak self] in
            self?.settings.presetID = id
            self?.showSelectedPreset()
        }
        item.image = Presets.swatch(palette)
        return item
    }

    private func submenu<T: Equatable>(_ title: String, options: [(String, T)], current: T,
                                       select: @escaping (T) -> Void) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu()
        for (label, value) in options {
            menu.addItem(ClosureMenuItem(label, state: value == current) { select(value) })
        }
        item.submenu = menu
        return item
    }

    // MARK: Actions

    private func toggleOpenAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't change Open at Login"
            alert.informativeText = "\(error.localizedDescription)\n\nLull needs to be in your Applications folder for this to work."
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }

    /// Saves the main display's wallpaper as it looks now, text included,
    /// at the display's full native resolution.
    private func saveStill() {
        guard let screen = NSScreen.screens.first,
              let (placement, showsText) = controller.wallpaperInfo(for: screen),
              let image = Snapshot.still(engine: engine, screen: screen, placement: placement,
                                         grain: settings.grain, text: settings.textStyle,
                                         showText: showsText) else { return }

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "Lull – \(Presets.resolve(settings.presetID).name).png"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try Snapshot.writePNG(image, to: url)
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}

/// A menu item that runs a closure.
final class ClosureMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(_ title: String, state: Bool = false, key: String = "", handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(fire), keyEquivalent: key)
        target = self
        self.state = state ? .on : .off
    }

    required init(coder: NSCoder) { fatalError("init(coder:) is not used") }

    @objc private func fire() { handler() }
}
