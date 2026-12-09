import AppKit

/// Keeps Duskbloom up to date from its GitHub releases. It looks for a newer
/// release when Duskbloom opens and every few hours after; the menu then offers
/// it. Choosing it downloads the release's Duskbloom.zip and checks it, then
/// "Restart to Update" quits Duskbloom, swaps the new app into place and opens
/// it again, without bringing anything to the front.
final class Updater {
    enum State: Equatable {
        case idle
        case available(version: String, zip: URL)
        case downloading(version: String, zip: URL, percent: Int)
        case failed(version: String, zip: URL)
        case ready(version: String, app: URL)
    }

    static let releasesAPI = URL(string: "https://api.github.com/repos/krisnemeth/duskbloom/releases/latest")!
    static let releasesPage = URL(string: "https://github.com/krisnemeth/duskbloom/releases/latest")!

    private(set) var state: State = .idle {
        didSet { if state != oldValue { onChange?() } }
    }
    var onChange: (() -> Void)?

    /// The running version; nil when run from `swift run`, which has no
    /// Info.plist, so a development build never updates itself.
    let current: String?
    private var timer: Timer?
    private var progress: NSKeyValueObservation?

    init(current: String? = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) {
        self.current = current
    }

    func start() {
        guard current != nil else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in self?.check() }
        timer = Timer.scheduledTimer(withTimeInterval: 6 * 60 * 60, repeats: true) { [weak self] _ in
            DispatchQueue.main.async { self?.check() }
        }
    }

    // MARK: Checking

    struct Release: Decodable {
        struct Asset: Decodable {
            let name: String
            let browser_download_url: URL
        }
        let tag_name: String
        let assets: [Asset]

        var version: String { tag_name.hasPrefix("v") ? String(tag_name.dropFirst()) : tag_name }
        var zip: URL? { assets.first { $0.name == "Duskbloom.zip" }?.browser_download_url }
    }

    func check() {
        switch state {
        case .idle, .available, .failed: break
        case .downloading, .ready: return // already on its way
        }
        Self.latest { [weak self] release in
            DispatchQueue.main.async { self?.found(release) }
        }
    }

    /// The latest release, or nil if GitHub can't be reached.
    static func latest(_ done: @escaping (Release?) -> Void) {
        var request = URLRequest(url: releasesAPI, timeoutInterval: 30)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        URLSession.shared.dataTask(with: request) { data, response, _ in
            guard let data, (response as? HTTPURLResponse)?.statusCode == 200 else { return done(nil) }
            done(try? JSONDecoder().decode(Release.self, from: data))
        }.resume()
    }

    private func found(_ release: Release?) {
        guard let release, let current, let zip = release.zip,
              Self.isNewer(release.version, than: current) else { return }
        switch state {
        case .available(let version, _), .failed(let version, _):
            if version == release.version { return }
        default: break
        }
        state = .available(version: release.version, zip: zip)
    }

    /// Compares dotted version numbers: 1.0.10 is newer than 1.0.9.
    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }
        let y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l > r }
        }
        return false
    }

    // MARK: Downloading

    func download() {
        let version: String, zip: URL
        switch state {
        case .available(let v, let z), .failed(let v, let z): (version, zip) = (v, z)
        default: return
        }
        // Duskbloom can only replace itself where the user can write; otherwise
        // the release page has the download.
        guard FileManager.default.isWritableFile(atPath: Bundle.main.bundleURL.deletingLastPathComponent().path) else {
            NSWorkspace.shared.open(Self.releasesPage)
            return
        }
        state = .downloading(version: version, zip: zip, percent: 0)
        let task = URLSession.shared.downloadTask(with: zip) { [weak self] file, response, _ in
            // The download is deleted when this returns, so unpack it now.
            var app: URL?
            if let file, (response as? HTTPURLResponse)?.statusCode == 200 {
                app = try? Self.unpack(file, expecting: version)
            }
            DispatchQueue.main.async { self?.downloaded(app, version: version, zip: zip) }
        }
        progress = task.progress.observe(\.fractionCompleted) { [weak self] p, _ in
            let percent = Int(p.fractionCompleted * 100)
            DispatchQueue.main.async {
                guard let self, case .downloading(let v, let z, let old) = self.state, percent > old else { return }
                self.state = .downloading(version: v, zip: z, percent: percent)
            }
        }
        task.resume()
    }

    private func downloaded(_ app: URL?, version: String, zip: URL) {
        progress = nil
        state = app.map { .ready(version: version, app: $0) } ?? .failed(version: version, zip: zip)
    }

    struct UpdateError: Error {}

    /// Unzips the release into Duskbloom's caches and checks it's Duskbloom, the
    /// version it should be, and intact.
    static func unpack(_ zip: URL, expecting version: String) throws -> URL {
        let fm = FileManager.default
        let folder = fm.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("com.krisnemeth.duskbloom/Update", isDirectory: true)
        try? fm.removeItem(at: folder)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        guard run("/usr/bin/ditto", "-x", "-k", zip.path, folder.path) else { throw UpdateError() }

        let app = folder.appendingPathComponent("Duskbloom.app")
        let plist = app.appendingPathComponent("Contents/Info.plist")
        guard let info = NSDictionary(contentsOf: plist),
              info["CFBundleIdentifier"] as? String == "com.krisnemeth.duskbloom",
              info["CFBundleShortVersionString"] as? String == version,
              run("/usr/bin/codesign", "--verify", "--deep", "--strict", app.path)
        else { throw UpdateError() }
        return app
    }

    @discardableResult
    private static func run(_ tool: String, _ arguments: String...) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return false }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }

    // MARK: Restarting

    /// Copies the new app next to this one, then, once Duskbloom has quit,
    /// swaps them and opens the new one in the background. If the swap
    /// fails, the old app goes back and opens instead.
    static let swapScript = """
        pid=$1 staged=$2 target=$3
        ditto "$staged" "$target.new" || { rm -rf "$target.new"; exit 1; }
        while kill -0 "$pid" 2>/dev/null; do sleep 0.2; done
        rm -rf "$target.old"
        if mv "$target" "$target.old"; then
            if mv "$target.new" "$target"; then
                rm -rf "$target.old"
            else
                mv "$target.old" "$target"
            fi
        fi
        rm -rf "$target.new" "$(dirname "$staged")"
        xattr -dr com.apple.quarantine "$target" 2>/dev/null
        open -g "$target"
        """

    func restart() {
        guard case .ready(_, let app) = state else { return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", Self.swapScript, "duskbloom-update",
                             String(ProcessInfo.processInfo.processIdentifier),
                             app.path, Bundle.main.bundleURL.path]
        guard (try? process.run()) != nil else {
            NSWorkspace.shared.open(Self.releasesPage)
            return
        }
        NSApp.terminate(nil)
    }

    // MARK: Menu

    /// The menu's update line, or nil when there's nothing to offer. It
    /// carries a badge, so it stands out at the top of the menu.
    func menuItem() -> UpdateMenuItem? {
        let item = UpdateMenuItem()
        guard item.show(state, updater: self) else { return nil }
        return item
    }
}

/// The update line in the menu. It follows the updater while the menu is
/// open: Update → Downloading… → Restart to Update.
final class UpdateMenuItem: NSMenuItem {
    private var handler: (() -> Void)?

    init() {
        super.init(title: "", action: #selector(fire), keyEquivalent: "")
        target = self
        badge = NSMenuItemBadge(count: 1)
    }

    required init(coder: NSCoder) { fatalError("init(coder:) is not used") }

    @objc private func fire() { handler?() }

    /// Shows the updater's state; false when there's no update to show.
    @discardableResult
    func show(_ state: Updater.State, updater: Updater) -> Bool {
        switch state {
        case .idle:
            return false
        case .available(let version, _):
            title = "Update to Duskbloom \(version)"
            handler = { [weak updater] in updater?.download() }
        case .downloading(_, _, let percent):
            title = "Downloading Update… \(percent)%"
            handler = nil
        case .failed:
            title = "Download Failed: Try Again"
            handler = { [weak updater] in updater?.download() }
        case .ready:
            title = "Restart to Update"
            handler = { [weak updater] in updater?.restart() }
        }
        // The menu enables items by their action, so no action greys it out.
        action = handler == nil ? nil : #selector(fire)
        return true
    }
}
