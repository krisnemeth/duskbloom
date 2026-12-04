import AppKit

struct RGB: Equatable {
    var r: Float, g: Float, b: Float

    init(r: Float, g: Float, b: Float) {
        self.r = r; self.g = g; self.b = b
    }

    init(_ hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))).scanHexInt64(&value)
        r = Float((value >> 16) & 0xFF) / 255
        g = Float((value >> 8) & 0xFF) / 255
        b = Float(value & 0xFF) / 255
    }

    func mixed(with other: RGB, _ t: Float) -> RGB {
        RGB(r: r + (other.r - r) * t, g: g + (other.g - g) * t, b: b + (other.b - b) * t)
    }

    var nsColor: NSColor {
        NSColor(srgbRed: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: 1)
    }
}

/// Grainient's three colours: light end, mid-tone, dark end.
struct Palette: Equatable {
    var light: RGB, mid: RGB, dark: RGB

    init(_ light: String, _ mid: String, _ dark: String) {
        self.light = RGB(light); self.mid = RGB(mid); self.dark = RGB(dark)
    }

    init(light: RGB, mid: RGB, dark: RGB) {
        self.light = light; self.mid = mid; self.dark = dark
    }

    func mixed(with other: Palette, _ t: Float) -> Palette {
        Palette(light: light.mixed(with: other.light, t),
                mid: mid.mixed(with: other.mid, t),
                dark: dark.mixed(with: other.dark, t))
    }
}

struct Preset {
    let id: String
    let name: String
    let palette: Palette
}

enum Season: String, CaseIterable {
    case winter, spring, summer, autumn

    /// Northern-hemisphere meteorological seasons, by local month.
    static func current(_ date: Date = Date()) -> Season {
        switch Calendar.current.component(.month, from: date) {
        case 12, 1, 2: return .winter
        case 3...5: return .spring
        case 6...8: return .summer
        default: return .autumn
        }
    }

    var presetID: String {
        switch self {
        case .winter: return "black-ice"
        case .spring: return "wisteria-disco"
        case .summer: return "lagoon"
        case .autumn: return "maple-mayhem"
        }
    }
}

enum Presets {
    /// Not a palette of its own: follows the season, like the portfolio.
    static let seasonalID = "seasonal"

    // Palettes from the portfolio (src/lib/seasonal-palettes.ts), plus the
    // React Bits default.
    static let all: [Preset] = [
        Preset(id: "tidewater", name: "Tidewater", palette: Palette("#a47451", "#3b899a", "#000116")),
        Preset(id: "black-ice", name: "Black Ice", palette: Palette("#7e9dad", "#386164", "#0a1a1d")),
        Preset(id: "wisteria-disco", name: "Wisteria Disco", palette: Palette("#e0a07f", "#7d52c4", "#140b2e")),
        Preset(id: "hanami-afterparty", name: "Hanami Afterparty", palette: Palette("#d8a3b5", "#c94f7c", "#22091c")),
        Preset(id: "lagoon", name: "Lagoon", palette: Palette("#d6b88c", "#25a3cf", "#0d3324")),
        Preset(id: "maple-mayhem", name: "Maple Mayhem", palette: Palette("#e0a252", "#b5441f", "#0b231a")),
        Preset(id: "grainient", name: "Grainient", palette: Palette("#FF9FFC", "#5227FF", "#B497CF")),
    ]

    /// The preset a stored ID shows today: the seasonal one resolves to
    /// the current season's preset, and unknown IDs fall back to the first.
    static func resolve(_ id: String, date: Date = Date()) -> Preset {
        let target = id == seasonalID ? Season.current(date).presetID : id
        return all.first { $0.id == target } ?? all[0]
    }

    /// A small horizontal swatch for menus.
    static func swatch(_ palette: Palette, size: NSSize = NSSize(width: 26, height: 14)) -> NSImage {
        NSImage(size: size, flipped: false) { rect in
            let path = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 4, yRadius: 4)
            NSGradient(colors: [palette.dark.nsColor, palette.mid.nsColor, palette.light.nsColor])?
                .draw(in: path, angle: 0)
            NSColor.black.withAlphaComponent(0.15).setStroke()
            path.lineWidth = 1
            path.stroke()
            return true
        }
    }
}
