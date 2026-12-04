import AppKit
import UniformTypeIdentifiers

/// Keeps macOS's own wallpaper (what Mission Control, the lock screen and
/// the login window show) matched to Drift's: a still of each display's
/// current frame, text included, refreshed whenever the look changes.
///
/// The first time it replaces a display's wallpaper it remembers the
/// original, and puts it back when matching is turned off.
final class SystemWallpaperSync {
    private let engine: Engine
    private let settings: Settings
    private let controller: WallpaperController
    private var pending: DispatchWorkItem?
    private var spaceObserver: NSObjectProtocol?
    /// The latest still for each display, by display UUID.
    private var latest: [String: URL] = [:]

    private static let originalsKey = "originalWallpapers"

    let folder: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Drift/Wallpapers", isDirectory: true)
    }()

    init(engine: Engine, settings: Settings, controller: WallpaperController) {
        self.engine = engine
        self.settings = settings
        self.controller = controller
        // macOS sets a wallpaper per Space, and only for the Space that's
        // showing, so each Space is matched when it's first visited.
        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.applyLatestToCurrentSpace() }
    }

    /// Refreshes the stills once changes settle: a palette blend takes
    /// 1.2 s, and text changes arrive with every keystroke.
    func schedule() {
        guard settings.matchSystemWallpaper else { return }
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.sync() }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
    }

    private func sync() {
        guard settings.matchSystemWallpaper else { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let stamp = Int(Date().timeIntervalSince1970)
        for screen in NSScreen.screens {
            guard let key = Self.key(for: screen),
                  let (placement, showsText) = controller.wallpaperInfo(for: screen),
                  let image = Snapshot.still(engine: engine, screen: screen, placement: placement,
                                             grain: settings.grain, text: settings.textStyle, showText: showsText)
            else { continue }
            // A new name each time: macOS caches wallpapers by path.
            let url = folder.appendingPathComponent("\(key)-\(stamp).jpg")
            do {
                try Self.writeJPEG(image, to: url)
                rememberOriginal(for: screen, key: key)
                try set(url, for: screen)
                latest[key] = url
                removeOldStills(for: key, keeping: url)
            } catch {
                NSLog("Drift: couldn't set the system wallpaper: \(error.localizedDescription)")
            }
        }
    }

    private func applyLatestToCurrentSpace() {
        guard settings.matchSystemWallpaper else { return }
        for screen in NSScreen.screens {
            guard let key = Self.key(for: screen), let url = latest[key],
                  NSWorkspace.shared.desktopImageURL(for: screen) != url else { continue }
            try? set(url, for: screen)
        }
    }

    private func set(_ url: URL, for screen: NSScreen) throws {
        try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [
            .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue,
            .allowClipping: true,
        ])
    }

    // MARK: The user's own wallpaper

    private func rememberOriginal(for screen: NSScreen, key: String) {
        var originals = UserDefaults.standard.dictionary(forKey: Self.originalsKey) as? [String: String] ?? [:]
        guard originals[key] == nil,
              let current = NSWorkspace.shared.desktopImageURL(for: screen),
              !current.path.hasPrefix(folder.path) else { return }
        originals[key] = current.absoluteString
        UserDefaults.standard.set(originals, forKey: Self.originalsKey)
    }

    /// Puts back each display's original wallpaper and deletes the stills.
    func restoreOriginals() {
        pending?.cancel()
        let originals = UserDefaults.standard.dictionary(forKey: Self.originalsKey) as? [String: String] ?? [:]
        for screen in NSScreen.screens {
            guard let key = Self.key(for: screen), let string = originals[key],
                  let url = URL(string: string) else { continue }
            try? set(url, for: screen)
        }
        UserDefaults.standard.removeObject(forKey: Self.originalsKey)
        latest = [:]
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Files

    private func removeOldStills(for key: String, keeping current: URL) {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.lastPathComponent.hasPrefix(key + "-") && file != current {
            try? FileManager.default.removeItem(at: file)
        }
    }

    private static func writeJPEG(_ image: CGImage, to url: URL) throws {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.92] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
    }

    /// A display's UUID: stable across restarts, unlike its display ID.
    private static func key(for screen: NSScreen) -> String? {
        guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
              let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String
    }
}
