import Foundation

enum PatternMode: String, CaseIterable {
    /// Each display shows its own pattern.
    case independent
    /// Every display shows the same pattern.
    case same
    /// One pattern across all displays, as if they were one canvas.
    case span

    var title: String {
        switch self {
        case .independent: return "Different on Each Display"
        case .same: return "Same on Each Display"
        case .span: return "One Pattern Across All"
        }
    }
}

/// Preferences, kept in UserDefaults.
final class Settings {
    private let defaults = UserDefaults.standard

    init() {
        defaults.register(defaults: [
            Key.presetID: Presets.defaultID,
            Key.speed: 1.0,
            Key.fps: 30,
            Key.sharp: true,
            Key.grain: true,
            Key.pauseOnBattery: false,
            Key.paused: false,
            Key.patternMode: PatternMode.independent.rawValue,
            Key.matchSystemWallpaper: true,
        ])
    }

    private enum Key {
        static let presetID = "presetID"
        static let speed = "speed"
        static let fps = "fps"
        static let sharp = "sharp"
        static let grain = "grain"
        static let style = "style"
        static let customPalette = "customPalette"
        static let customPresets = "customPresets"
        static let pauseOnBattery = "pauseOnBattery"
        static let paused = "paused"
        static let patternMode = "patternMode"
        static let textStyle = "textStyle"
        static let matchSystemWallpaper = "matchSystemWallpaper"
    }

    var presetID: String {
        get {
            let id = defaults.string(forKey: Key.presetID) ?? Presets.defaultID
            // There used to be a Seasonal palette that followed the
            // calendar; it stays on the one it was showing.
            return id == "seasonal" ? Self.seasonalPresetID() : id
        }
        set { defaults.set(newValue, forKey: Key.presetID) }
    }

    /// The user's own palettes, newest last. Before these, there was one
    /// unnamed custom palette; it carries over as "My Colours".
    var customPresets: [Preset] {
        get {
            if let data = defaults.data(forKey: Key.customPresets),
               let stored = try? JSONDecoder().decode([StoredPreset].self, from: data) {
                return stored.compactMap(\.preset)
            }
            if let hex = defaults.stringArray(forKey: Key.customPalette), hex.count == 3 {
                return [Preset(id: "custom", name: "My Colours", palette: Palette(hex[0], hex[1], hex[2]))]
            }
            return []
        }
        set { defaults.set(try? JSONEncoder().encode(newValue.map(StoredPreset.init)), forKey: Key.customPresets) }
    }

    /// A preset by id: one of the user's own, or a built-in one.
    func preset(_ id: String) -> Preset {
        customPresets.first { $0.id == id } ?? Presets.resolve(id)
    }

    func isCustom(_ id: String) -> Bool { customPresets.contains { $0.id == id } }

    /// The colours on screen.
    var palette: Palette { preset(presetID).palette }
    var paletteName: String { preset(presetID).name }

    /// The preset the old Seasonal palette showed this month.
    private static func seasonalPresetID(_ date: Date = Date()) -> String {
        switch Calendar.current.component(.month, from: date) {
        case 12, 1, 2: return "black-ice"
        case 3...5: return "wisteria-disco"
        case 6...8: return "lagoon"
        default: return "maple-mayhem"
        }
    }

    /// The speeds the menu offers, as multiples of each style's own pace.
    /// They're far apart because the styles move slowly: 2× of a slow
    /// drift is hard to tell from 1×.
    static let speeds: [(name: String, value: Double)] = [("Slow", 0.4), ("Normal", 1), ("Fast", 3)]

    /// Multiplies every style's time speed. A value from an older version
    /// (0.5 or 2) snaps to the nearest speed on offer.
    var speed: Double {
        get {
            let stored = defaults.double(forKey: Key.speed)
            guard stored > 0 else { return 1 }
            return Self.speeds.map(\.value).min { abs(log($0 / stored)) < abs(log($1 / stored)) }!
        }
        set { defaults.set(newValue, forKey: Key.speed) }
    }

    var fps: Int {
        get { defaults.integer(forKey: Key.fps) }
        set { defaults.set(newValue, forKey: Key.fps) }
    }

    /// Render every display at its full native resolution. Otherwise,
    /// render one pixel per point: native on standard displays, half on
    /// Retina ones (the gradient is soft, so it barely shows).
    var sharp: Bool {
        get { defaults.bool(forKey: Key.sharp) }
        set { defaults.set(newValue, forKey: Key.sharp) }
    }

    /// What the wallpaper draws. Before styles, there was a Film Grain
    /// switch; with it off, the wallpaper was what's now Clean.
    var style: Style {
        get {
            if let raw = defaults.string(forKey: Key.style), let style = Style(rawValue: raw) { return style }
            return defaults.bool(forKey: Key.grain) ? .grainient : .clean
        }
        set { defaults.set(newValue.rawValue, forKey: Key.style) }
    }

    var pauseOnBattery: Bool {
        get { defaults.bool(forKey: Key.pauseOnBattery) }
        set { defaults.set(newValue, forKey: Key.pauseOnBattery) }
    }

    var paused: Bool {
        get { defaults.bool(forKey: Key.paused) }
        set { defaults.set(newValue, forKey: Key.paused) }
    }

    var patternMode: PatternMode {
        get { PatternMode(rawValue: defaults.string(forKey: Key.patternMode) ?? "") ?? .independent }
        set { defaults.set(newValue.rawValue, forKey: Key.patternMode) }
    }

    /// Keep macOS's own wallpaper (Mission Control, lock screen, login
    /// window) set to a still of Duskbloom's.
    var matchSystemWallpaper: Bool {
        get { defaults.bool(forKey: Key.matchSystemWallpaper) }
        set { defaults.set(newValue, forKey: Key.matchSystemWallpaper) }
    }

    var textStyle: TextStyle {
        get {
            guard let data = defaults.data(forKey: Key.textStyle),
                  let style = try? JSONDecoder().decode(TextStyle.self, from: data) else { return TextStyle() }
            return style
        }
        set { defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.textStyle) }
    }
}

/// How a custom preset is kept in UserDefaults.
private struct StoredPreset: Codable {
    let id: String
    let name: String
    let colors: [String]

    init(_ preset: Preset) {
        id = preset.id
        name = preset.name
        colors = [preset.palette.light.hex, preset.palette.mid.hex, preset.palette.dark.hex]
    }

    var preset: Preset? {
        guard colors.count == 3 else { return nil }
        return Preset(id: id, name: name, palette: Palette(colors[0], colors[1], colors[2]))
    }
}
