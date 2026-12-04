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
            Key.presetID: Presets.seasonalID,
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
        static let pauseOnBattery = "pauseOnBattery"
        static let paused = "paused"
        static let patternMode = "patternMode"
        static let textStyle = "textStyle"
        static let matchSystemWallpaper = "matchSystemWallpaper"
    }

    var presetID: String {
        get { defaults.string(forKey: Key.presetID) ?? Presets.seasonalID }
        set { defaults.set(newValue, forKey: Key.presetID) }
    }

    /// Multiplies Grainient's own time speed.
    var speed: Double {
        get { defaults.double(forKey: Key.speed) }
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
    /// window) set to a still of Lull's.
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
