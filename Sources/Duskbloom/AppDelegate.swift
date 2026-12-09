import AppKit
import ServiceManagement
import UniformTypeIdentifiers

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = Settings()
    private var engine: Engine!
    private var controller: WallpaperController!
    private var statusItem: NSStatusItem!
    private var systemWallpaper: SystemWallpaperSync!
    private var shownPresetID = ""
    private let updater = Updater()
    /// The update line while the menu is open, so it can follow a download.
    private weak var updateItem: UpdateMenuItem?
    private lazy var textWindow = TextSettingsWindowController(
        model: TextSettingsModel(style: settings.textStyle) { [weak self] style in
            self?.settings.textStyle = style
            self?.controller.applyText()
        })

    /// Makes and edits custom palettes. While it's open, the desktop
    /// previews them in the style they were opened from.
    private lazy var colorsWindow: CustomColorsWindowController = {
        let model = CustomColorsModel(palette: settings.palette)
        let window = CustomColorsWindowController(model: model)
        model.onPreview = { [weak self] palette in self?.controller.setPalette(palette) }
        model.onSave = { [weak self] preset in self?.saveCustom(preset) }
        model.onDelete = { [weak self] id in self?.deleteCustom(id) }
        model.onCancel = { [weak self] in
            self?.colorsWindow.finish()
            self?.endPreview()
        }
        window.onDismiss = { [weak self] in self?.endPreview() }
        return window
    }()
    /// The style the custom palette window previews in.
    private var previewStyle: Style = .grainient

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            engine = try Engine()
        } catch {
            let alert = NSAlert()
            alert.messageText = "Duskbloom can't start"
            alert.informativeText = error.localizedDescription
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        engine.speed = settings.speed
        engine.style = settings.style
        shownPresetID = currentPaletteID
        engine.setPalette(settings.palette, animated: false)
        controller = WallpaperController(engine: engine, settings: settings)
        systemWallpaper = SystemWallpaperSync(engine: engine, settings: settings, controller: controller)
        controller.onLookChange = { [weak self] in self?.systemWallpaper.schedule() }
        systemWallpaper.schedule()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = Self.menuBarIcon()
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        updater.onChange = { [weak self] in
            guard let self, let item = updateItem else { return }
            item.show(updater.state, updater: updater)
        }
        updater.start()
    }

    /// The palette on screen: a built-in preset's id or a custom one's.
    private var currentPaletteID: String {
        settings.isCustom(settings.presetID) ? settings.presetID : Presets.resolve(settings.presetID).id
    }

    private func showSelectedPreset() {
        guard currentPaletteID != shownPresetID else { return }
        shownPresetID = currentPaletteID
        controller.setPalette(settings.palette)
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
        image.accessibilityDescription = "Duskbloom"
        return image
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        // A new version, when there is one, comes first.
        if let item = updater.menuItem() {
            updateItem = item
            menu.addItem(item)
            menu.addItem(.separator())
        }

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
        menu.addItem(submenu("Speed", options: Settings.speeds.map { ($0.name, $0.value) },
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
        match.toolTip = "Sets the wallpaper in System Settings to a still of Duskbloom's, so Mission Control, the lock screen and the login window match. Turn off to put your own wallpaper back."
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
        menu.addItem(ClosureMenuItem("About Duskbloom") {
            NSApp.activate(ignoringOtherApps: true)
            NSApp.orderFrontStandardAboutPanel(options: [
                .credits: NSAttributedString(
                    string: "Animated gradient wallpapers.\nShaders adapted from Grainient, Aurora, Soft Aurora, Orb and Gradient Blinds by React Bits.",
                    attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor]),
            ])
        })
        menu.addItem(ClosureMenuItem("Quit Duskbloom", key: "q") { NSApp.terminate(nil) })
    }

    private func header(_ title: String) -> NSMenuItem {
        if #available(macOS 14.0, *) { return .sectionHeader(title: title) }
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func paletteMenu(for style: Style) -> NSMenu {
        let menu = NSMenu()
        for preset in Presets.all {
            menu.addItem(presetItem(style: style, id: preset.id, title: preset.name, palette: preset.palette))
        }
        menu.addItem(.separator())
        let customs = settings.customPresets
        if !customs.isEmpty {
            menu.addItem(header("Custom"))
            for preset in customs {
                let item = presetItem(style: style, id: preset.id, title: preset.name, palette: preset.palette)
                item.keyEquivalentModifierMask = []
                item.toolTip = "Hold Option to edit."
                menu.addItem(item)
                // Shown in its place while Option is held.
                let edit = ClosureMenuItem("Edit \u{201C}\(preset.name)\u{201D}…") { [weak self] in
                    self?.openCustom(style: style, editing: preset)
                }
                edit.image = Presets.swatch(preset.palette)
                edit.keyEquivalentModifierMask = .option
                edit.isAlternate = true
                menu.addItem(edit)
            }
        }
        let add = ClosureMenuItem("Add Custom…") { [weak self] in self?.openCustom(style: style, editing: nil) }
        add.image = NSImage(systemSymbolName: "plus", accessibilityDescription: nil)
        add.toolTip = "Pick your own three colours and name them."
        menu.addItem(add)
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
        if colorsWindow.window?.isVisible == true { colorsWindow.finish() }
        settings.presetID = presetID
        settings.style = style
        show(style: style)
        showSelectedPreset()
    }

    /// Draws in a style, saved or not.
    private func show(style: Style) {
        guard engine.style != style else { return }
        engine.style = style
        controller.apply()
    }

    // MARK: Custom palettes

    private func openCustom(style: Style, editing preset: Preset?) {
        previewStyle = style
        show(style: style)
        if let preset {
            colorsWindow.model.start(name: preset.name, palette: preset.palette, editing: preset.id)
            colorsWindow.present(title: "Edit Custom Palette")
        } else {
            let names = Set(settings.customPresets.map(\.name))
            let name = (1...).lazy.map { "Custom \($0)" }.first { !names.contains($0) }!
            colorsWindow.model.start(name: name, palette: settings.palette, editing: nil)
            colorsWindow.present(title: "Add Custom Palette")
        }
    }

    private func saveCustom(_ preset: Preset) {
        var presets = settings.customPresets
        if let i = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[i] = preset
        } else {
            presets.append(preset)
        }
        settings.customPresets = presets
        colorsWindow.finish()
        settings.presetID = preset.id
        settings.style = previewStyle
        shownPresetID = preset.id
        controller.setPalette(preset.palette)
    }

    private func deleteCustom(_ id: String) {
        settings.customPresets.removeAll { $0.id == id }
        if settings.presetID == id { settings.presetID = Presets.defaultID }
        colorsWindow.finish()
        endPreview()
    }

    /// Back to the saved style and palette.
    private func endPreview() {
        show(style: settings.style)
        shownPresetID = currentPaletteID
        controller.setPalette(settings.palette)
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
            alert.informativeText = "\(error.localizedDescription)\n\nDuskbloom needs to be in your Applications folder for this to work."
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
        panel.nameFieldStringValue = "Duskbloom – \(settings.style.title), \(settings.paletteName).png"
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
