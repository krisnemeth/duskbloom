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

    /// Turned round the colour wheel by `radians`, in YIQ (keeping its
    /// brightness), clamped to sRGB.
    func turned(by radians: Float) -> RGB {
        let y = 0.299 * r + 0.587 * g + 0.114 * b
        var i = 0.596 * r - 0.274 * g - 0.322 * b
        var q = 0.211 * r - 0.523 * g + 0.312 * b
        let angle = atan2(q, i) + radians, chroma = (i * i + q * q).squareRoot()
        i = chroma * cos(angle); q = chroma * sin(angle)
        func clamp(_ v: Float) -> Float { min(max(v, 0), 1) }
        return RGB(r: clamp(y + 0.956 * i + 0.621 * q), g: clamp(y - 0.272 * i - 0.647 * q),
                   b: clamp(y - 1.106 * i + 1.703 * q))
    }

    init(_ color: NSColor) {
        let c = color.usingColorSpace(.sRGB) ?? .black
        r = Float(c.redComponent); g = Float(c.greenComponent); b = Float(c.blueComponent)
    }

    var hex: String {
        func byte(_ v: Float) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        return String(format: "#%02x%02x%02x", byte(r), byte(g), byte(b))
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

enum Presets {
    /// What a first launch shows.
    static let defaultID = "wisteria-disco"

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
        Preset(id: "red-static", name: "Red Static", palette: Palette("#ee3f9e", "#c4102c", "#0a0306")),
    ]

    /// A built-in preset by id; unknown ids get the default.
    static func resolve(_ id: String) -> Preset {
        all.first { $0.id == id } ?? all.first { $0.id == defaultID }!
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
