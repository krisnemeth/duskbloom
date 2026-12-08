import Foundation

/// A kind of wallpaper. Every style takes the same three-colour palettes,
/// so any preset works with any style.
enum Style: String, CaseIterable {
    case grainient
    /// Grainient without the film grain.
    case clean
    case aurora
    case softAurora = "soft-aurora"
    case orb
    case blinds
    case bWall = "b-wall"

    var title: String {
        switch self {
        case .grainient: return "Grainient"
        case .clean: return "Clean"
        case .aurora: return "Aurora"
        case .softAurora: return "Soft Aurora"
        case .orb: return "Orb"
        case .blinds: return "Blinds"
        case .bWall: return "B-Wall"
        }
    }

    /// The fragment function that draws it, in `Shader.source`.
    var fragmentFunction: String {
        switch self {
        case .grainient, .clean: return "fmain"
        case .aurora: return "faurora"
        case .softAurora: return "fsoft"
        case .orb: return "forb"
        case .blinds: return "fblinds"
        case .bWall: return "fbwall"
        }
    }

    /// The auroras and B-Wall are soft glow with no fine detail, and their
    /// noise is costly per pixel, so they render at a lower resolution and the
    /// display scales them up. It doesn't show; it saves most of the GPU.
    var maxPixelsPerPoint: CGFloat {
        switch self {
        case .aurora: return 0.75
        case .softAurora: return 0.5
        // B-Wall's threads are soft glows a point or more wide, so they
        // hold up too, and its light behind is many layers of noise.
        case .bWall: return 0.75
        default: return .infinity
        }
    }

    var index: UInt32 { UInt32(Self.allCases.firstIndex(of: self)!) }

    init(index: UInt32) {
        self = Self.allCases.indices.contains(Int(index)) ? Self.allCases[Int(index)] : .grainient
    }
}

/// OKLCH, for Aurora, which blends its colours in that space as the
/// original does.
enum Oklch {
    /// (lightness, chroma, hue in radians) of an sRGB colour.
    static func from(_ c: RGB) -> (Float, Float, Float) {
        func linear(_ v: Float) -> Float { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        let r = linear(c.r), g = linear(c.g), b = linear(c.b)
        let l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
        let m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
        let s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
        let L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
        let A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
        let B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
        return (L, (A * A + B * B).squareRoot(), atan2(B, A))
    }

    /// Stops for a ramp, with hues unwrapped so each step turns the short
    /// way round the colour wheel.
    static func stops(_ colors: [RGB]) -> [(Float, Float, Float)] {
        var result: [(Float, Float, Float)] = []
        for color in colors {
            var lch = from(color)
            if let previous = result.last {
                while lch.2 - previous.2 > .pi { lch.2 -= 2 * .pi }
                while lch.2 - previous.2 < -.pi { lch.2 += 2 * .pi }
            }
            result.append(lch)
        }
        return result
    }
}
