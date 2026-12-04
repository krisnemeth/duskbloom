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
        engine.style = settings.style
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

    /// The app icon as a menu bar glyph: its squircle as an outline, with
    /// the orb's soft glow inside, sitting a little low as on the icon. A
    /// template image, so macOS tints it for light and dark menu bars.
    static func menuBarIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            // The outline is a filled ring between two squircles, the inner
            // one's corners tighter by the line width, as an offset curve's
            // would be. (Stroking the shape leaves hairline seams.)
            let line: CGFloat = 1.3
            let outer = rect.insetBy(dx: 1.6, dy: 1.6)
            let inner = outer.insetBy(dx: line, dy: line)
            context.addPath(Snapshot.squircle(in: outer))
            context.addPath(Snapshot.squircle(in: inner, corner: (0.3 * outer.width - line) / inner.width))
            context.setFillColor(NSColor.black.cgColor)
            context.fillPath(using: .evenOdd)

            context.saveGState()
            context.addPath(Snapshot.squircle(in: inner.insetBy(dx: 0.7, dy: 0.7)))
            context.clip()
            let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                  colors: [NSColor.black.cgColor,
                                           NSColor.black.withAlphaComponent(0.55).cgColor,
                                           NSColor.clear.cgColor] as CFArray,
                                  locations: [0, 0.45, 1])!
            let center = CGPoint(x: rect.midX, y: rect.midY - 0.7)
            context.drawRadialGradient(glow, startCenter: center, startRadius: 0,
                                       endCenter: center, endRadius: outer.width * 0.43,
                                       options: [])
            context.restoreGState()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Lull"
        return image
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        // One row per style; each opens the palettes, so any palette goes
        // with any style.
        menu.addItem(header("Wallpaper"))
        for style in Style.allCases {
            let item = NSMenuItem(title: style.title, action: nil, keyEquivalent: "")
            item.state = settings.style == style ? .on : .off
            item.submenu = paletteMenu(for: style)
            menu.addItem(item)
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
                    string: "Animated gradient wallpapers.\nShaders adapted from Grainient, Aurora, Soft Aurora, Orb and Gradient Blinds by React Bits.",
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

    private func paletteMenu(for style: Style) -> NSMenu {
        let menu = NSMenu()
        let season = Season.current()
        menu.addItem(presetItem(style: style, id: Presets.seasonalID,
                                title: "Seasonal (\(season.rawValue.capitalized))",
                                palette: Presets.resolve(Presets.seasonalID).palette))
        menu.addItem(.separator())
        for preset in Presets.all {
            menu.addItem(presetItem(style: style, id: preset.id, title: preset.name, palette: preset.palette))
        }
        return menu
    }

    private func presetItem(style: Style, id: String, title: String, palette: Palette) -> NSMenuItem {
        let selected = settings.style == style && settings.presetID == id
        let item = ClosureMenuItem(title, state: selected) { [weak self] in
            self?.select(style: style, presetID: id)
        }
        item.image = Presets.swatch(palette)
        return item
    }

    private func select(style: Style, presetID: String) {
        settings.presetID = presetID
        if style != settings.style {
            settings.style = style
            engine.style = style
            controller.apply()
        }
        showSelectedPreset()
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
                                         text: settings.textStyle,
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
