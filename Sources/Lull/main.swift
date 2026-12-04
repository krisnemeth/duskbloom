import AppKit

let arguments = CommandLine.arguments

// `Lull --render-icon <out.png>` writes the 1024 px app icon and exits;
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

// `Lull --bench` prints the GPU time per frame at common display sizes.
if arguments.count == 2, arguments[1] == "--bench" {
    Snapshot.benchmark(engine: try! Engine())
    exit(0)
}

// `Lull --still <out.png> [width height]` saves the wallpaper as it's
// set up now (preset and text), at 2560 × 1440 unless a size is given.
if arguments.count >= 3, arguments[1] == "--still" {
    let settings = Settings()
    let engine = try! Engine()
    engine.setPalette(Presets.resolve(settings.presetID).palette, animated: false)
    let width = arguments.count >= 5 ? Int(arguments[3]) ?? 2560 : 2560
    let height = arguments.count >= 5 ? Int(arguments[4]) ?? 1440 : 1440
    let size = CGSize(width: width, height: height)
    guard let image = Snapshot.still(engine: engine, size: size, placement: Placement(canvas: size),
                                     pxPerPt: 1, grain: settings.grain, text: settings.textStyle, showText: true) else {
        exit(1)
    }
    try! Snapshot.writePNG(image, to: URL(fileURLWithPath: arguments[2]))
    exit(0)
}

// `Lull --video <out.mp4> <preset-id> [seconds]` renders a looping video
// of a preset (and a poster .jpg beside it), for the website.
if arguments.count >= 4, arguments[1] == "--video" {
    guard let preset = Presets.all.first(where: { $0.id == arguments[3] }) else {
        FileHandle.standardError.write("Unknown preset. Presets: \(Presets.all.map(\.id).joined(separator: ", "))\n".data(using: .utf8)!)
        exit(1)
    }
    let seconds = arguments.count >= 5 ? Double(arguments[4]) ?? 12 : 12
    do {
        try VideoExport.render(engine: try Engine(), preset: preset, to: URL(fileURLWithPath: arguments[2]), seconds: seconds)
        exit(0)
    } catch {
        FileHandle.standardError.write("video failed: \(error)\n".data(using: .utf8)!)
        exit(1)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
app.run()
