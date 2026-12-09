import AppKit

let arguments = CommandLine.arguments

// `Duskbloom --render-icon <out.png>` writes the 1024 px app icon and exits;
// the build script uses it to make AppIcon.icns.
if arguments.count >= 3, arguments[1] == "--render-icon" {
    do {
        let glow = arguments.count >= 4 ? Snapshot.IconGlow(rawValue: arguments[3]) ?? .orb : .orb
        try Snapshot.renderIcon(engine: try Engine(), to: URL(fileURLWithPath: arguments[2]), glow: glow)
        exit(0)
    } catch {
        FileHandle.standardError.write("render-icon failed: \(error)\n".data(using: .utf8)!)
        exit(1)
    }
}

// `Duskbloom --render-glyph <out.png>` writes the menu bar glyph at 8×, on
// light and dark menu bars, for checking it.
if arguments.count >= 3, arguments[1] == "--render-glyph" {
    let glyph = AppDelegate.menuBarIcon()
    let scale: CGFloat = 8, side = 18 * scale
    let out = NSImage(size: NSSize(width: side * 2, height: side), flipped: false) { _ in
        for (i, (bg, ink)) in [(NSColor(white: 0.93, alpha: 1), NSColor(white: 0.1, alpha: 1)),
                               (NSColor(white: 0.16, alpha: 1), NSColor(white: 0.95, alpha: 1))].enumerated() {
            let cell = NSRect(x: CGFloat(i) * side, y: 0, width: side, height: side)
            bg.setFill(); cell.fill()
            let tinted = NSImage(size: cell.size, flipped: false) { r in
                glyph.draw(in: r); ink.set(); r.fill(using: .sourceAtop); return true
            }
            tinted.draw(in: cell)
        }
        return true
    }
    var rect = NSRect(origin: .zero, size: out.size)
    let rep = NSBitmapImageRep(cgImage: out.cgImage(forProposedRect: &rect, context: nil, hints: nil)!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: arguments[2]))
    exit(0)
}

// `Duskbloom --check-update [as-version]` asks GitHub for the latest release,
// as the running version (or as-version) would, and if it's newer,
// downloads and unpacks it into Duskbloom's caches the way the menu does.
if arguments.count >= 2, arguments[1] == "--check-update" {
    let current = arguments.count >= 3 ? arguments[2]
        : Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    let done = DispatchSemaphore(value: 0)
    var latest: Updater.Release?
    Updater.latest { latest = $0; done.signal() }
    done.wait()
    guard let latest, let zip = latest.zip else { print("No release found"); exit(1) }
    print("Running \(current), latest \(latest.version)")
    guard Updater.isNewer(latest.version, than: current) else { print("Up to date"); exit(0) }
    guard let data = try? Data(contentsOf: zip) else { print("Download failed"); exit(1) }
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("Duskbloom-update.zip")
    try! data.write(to: file)
    do {
        print("Ready: \(try Updater.unpack(file, expecting: latest.version).path)")
        exit(0)
    } catch {
        print("Unpacking or checking failed")
        exit(1)
    }
}

// `Duskbloom --bench [style]` prints the GPU time per frame at common display sizes.
if arguments.count >= 2, arguments[1] == "--bench" {
    let engine = try! Engine()
    engine.style = arguments.count >= 3 ? Style(rawValue: arguments[2]) ?? .grainient : .grainient
    Snapshot.benchmark(engine: engine)
    exit(0)
}

// `Duskbloom --still <out.png> [width height [style [preset]]]` saves the
// wallpaper as it's set up now (preset and text), at 2560 × 1440 unless a
// size is given, or with another style or preset.
if arguments.count >= 3, arguments[1] == "--still" {
    let settings = Settings()
    let engine = try! Engine()
    let presetID = arguments.count >= 7 ? arguments[6] : settings.presetID
    engine.setPalette(settings.preset(presetID).palette, animated: false)
    engine.style = arguments.count >= 6 ? Style(rawValue: arguments[5]) ?? settings.style : settings.style
    let width = arguments.count >= 5 ? Int(arguments[3]) ?? 2560 : 2560
    let height = arguments.count >= 5 ? Int(arguments[4]) ?? 1440 : 1440
    let size = CGSize(width: width, height: height)
    guard let image = Snapshot.still(engine: engine, size: size, placement: Placement(canvas: size),
                                     pxPerPt: 1, text: settings.textStyle, showText: true) else {
        exit(1)
    }
    try! Snapshot.writePNG(image, to: URL(fileURLWithPath: arguments[2]))
    exit(0)
}

// `Duskbloom --video <out.mp4> <preset-id> [seconds [style [width height]]]`
// renders a looping video of a preset (and a poster .jpg beside it), for
// the website.
if arguments.count >= 4, arguments[1] == "--video" {
    guard let preset = Presets.all.first(where: { $0.id == arguments[3] }) else {
        FileHandle.standardError.write("Unknown preset. Presets: \(Presets.all.map(\.id).joined(separator: ", "))\n".data(using: .utf8)!)
        exit(1)
    }
    let seconds = arguments.count >= 5 ? Double(arguments[4]) ?? 12 : 12
    do {
        let style = arguments.count >= 6 ? Style(rawValue: arguments[5]) ?? .clean : .clean
        let width = arguments.count >= 8 ? Int(arguments[6]) ?? 1728 : 1728
        let height = arguments.count >= 8 ? Int(arguments[7]) ?? 1116 : 1116
        try VideoExport.render(engine: try Engine(), preset: preset, to: URL(fileURLWithPath: arguments[2]),
                               seconds: seconds, width: width, height: height, style: style)
        exit(0)
    } catch {
        FileHandle.standardError.write("video failed: \(error)\n".data(using: .utf8)!)
        exit(1)
    }
}

// Duskbloom was called Lull: see Migration.swift.
Migration.runBridgeIfNeeded()
Migration.adoptLull()

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
app.run()
