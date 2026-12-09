import AppKit
import ServiceManagement

/// Duskbloom was called Lull until 1.3.0, with its own bundle ID, so its
/// settings lived under another name. Two things carry people over:
///
/// - The bridge. Lull's updater only installs a Lull.app with Lull's bundle
///   ID, so each release also ships Lull.zip: this same program, labelled
///   as Lull, with Duskbloom.app inside. Lull's updater installs it and opens
///   it; opened as Lull, it puts Duskbloom.app beside itself, hands on Open
///   at Login, opens Duskbloom and removes itself (`runBridgeIfNeeded`).
/// - Adoption. The first time Duskbloom opens, it takes Lull's settings and
///   tidies away what's left of Lull (`adoptLull`), however it was installed.
enum Migration {
    static let lullID = "com.krisnemeth.lull"
    static let duskbloomID = "com.krisnemeth.duskbloom"
    /// Left in Lull's settings by the bridge when Lull opened at login.
    static let openAtLoginKey = "migrationOpenAtLogin"

    // MARK: Bridge

    /// When running as the bridge, moves to Duskbloom and exits; otherwise
    /// returns at once.
    static func runBridgeIfNeeded() {
        guard Bundle.main.bundleIdentifier == lullID else { return }
        let fm = FileManager.default
        let lull = Bundle.main.bundleURL
        let inner = lull.appendingPathComponent("Contents/Library/Duskbloom.app")
        let target = lull.deletingLastPathComponent().appendingPathComponent("Duskbloom.app")

        // An installed Duskbloom is kept; otherwise the one inside goes in.
        if !fm.fileExists(atPath: target.path) {
            let staged = target.deletingLastPathComponent().appendingPathComponent("Duskbloom.app.new")
            try? fm.removeItem(at: staged)
            guard run("/usr/bin/ditto", inner.path, staged.path),
                  (try? fm.moveItem(at: staged, to: target)) != nil else {
                try? fm.removeItem(at: staged)
                NSLog("Duskbloom: couldn't install \(target.path)")
                NSWorkspace.shared.open(Updater.releasesPage)
                exit(1)
            }
        }

        // Open at Login belongs to Lull.app, which is going: Duskbloom
        // takes it on from this note.
        if SMAppService.mainApp.status == .enabled {
            try? SMAppService.mainApp.unregister()
            UserDefaults.standard.set(true, forKey: openAtLoginKey)
        }
        UserDefaults.standard.synchronize()

        // Once this has quit, remove it and open Duskbloom, in the
        // background as an update does.
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", """
            pid=$1 lull=$2 target=$3
            while kill -0 "$pid" 2>/dev/null; do sleep 0.2; done
            rm -rf "$lull"
            xattr -dr com.apple.quarantine "$target" 2>/dev/null
            open -g "$target"
            """, "duskbloom-bridge", String(ProcessInfo.processInfo.processIdentifier), lull.path, target.path]
        try? process.run()
        exit(0)
    }

    // MARK: Adoption

    /// Takes Lull's settings, the first time Duskbloom opens, and removes
    /// what's left of Lull. Does nothing once Lull's settings are gone.
    static func adoptLull() {
        guard Bundle.main.bundleIdentifier == duskbloomID else { return } // not from `swift run`
        let defaults = UserDefaults.standard
        guard defaults.persistentDomain(forName: lullID)?.isEmpty == false else { return }

        // Lull may still be open (Duskbloom installed from the disk image
        // or the install command): quit it, so its settings are final.
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: lullID)
        running.forEach { $0.terminate() }
        let deadline = Date().addingTimeInterval(5)
        while running.contains(where: { !$0.isTerminated }), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }

        var lull = defaults.persistentDomain(forName: lullID) ?? [:]
        let openAtLogin = lull.removeValue(forKey: openAtLoginKey) as? Bool == true
        // Settings Duskbloom already has win; there are none on a first run.
        let own = defaults.persistentDomain(forName: duskbloomID) ?? [:]
        defaults.setPersistentDomain(lull.merging(own) { _, mine in mine }, forName: duskbloomID)
        defaults.removePersistentDomain(forName: lullID)
        if openAtLogin {
            try? SMAppService.mainApp.register()
        }

        // Lull's app, its wallpaper stills (Duskbloom makes its own) and its caches.
        let fm = FileManager.default
        let folders = [Bundle.main.bundleURL.deletingLastPathComponent(),
                       URL(fileURLWithPath: "/Applications"),
                       fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications")]
        for app in Set(folders.map { $0.appendingPathComponent("Lull.app").standardizedFileURL })
        where Bundle(url: app)?.bundleIdentifier == lullID {
            try? fm.trashItem(at: app, resultingItemURL: nil)
        }
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? fm.removeItem(at: support.appendingPathComponent("Lull", isDirectory: true))
        let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        try? fm.removeItem(at: caches.appendingPathComponent(lullID, isDirectory: true))
    }

    @discardableResult
    private static func run(_ tool: String, _ arguments: String...) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        guard (try? process.run()) != nil else { return false }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }
}
