import AppKit
import Metal
import UniformTypeIdentifiers

/// Renders single frames off screen, at any size. The gradient is
/// procedural, so a 6K still is drawn at 6K rather than scaled up.
enum Snapshot {
    static func render(engine: Engine, uniforms: Uniforms, width: Int, height: Int) -> CGImage? {
        guard let (texture, _) = engine.renderOffscreen(uniforms, width: width, height: height) else { return nil }
        let bytesPerRow = width * 4
        var bytes = [UInt8](repeating: 0, count: bytesPerRow * height)
        texture.getBytes(&bytes, bytesPerRow: bytesPerRow,
                         from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: bytesPerRow,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGBitmapInfo.byteOrder32Little.rawValue
                | CGImageAlphaInfo.noneSkipFirst.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    /// One display's wallpaper as it looks now, text included, at the
    /// display's full native resolution.
    static func still(engine: Engine, screen: NSScreen, placement: Placement,
                      text: TextStyle, showText: Bool) -> CGImage? {
        still(engine: engine, size: screen.frame.size, placement: placement, pxPerPt: screen.backingScaleFactor,
              text: text, showText: showText)
    }

    /// A still of `size` points at `pxPerPt` pixels per point.
    static func still(engine: Engine, size points: CGSize, placement: Placement, pxPerPt scale: CGFloat,
                      text: TextStyle, showText: Bool) -> CGImage? {
        let width = Int(points.width * scale), height = Int(points.height * scale)
        let uniforms = engine.uniforms(placement: placement, drawable: CGSize(width: width, height: height),
                                       pxPerPt: scale)
        guard let gradient = render(engine: engine, uniforms: uniforms, width: width, height: height) else { return nil }
        guard showText, text.enabled else { return gradient }

        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return gradient }
        context.draw(gradient, in: CGRect(x: 0, y: 0, width: width, height: height))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        context.scaleBy(x: scale, y: scale)
        context.setAlpha(CGFloat(text.opacity))
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        TextLayout.draw(text, palette: engine.targetPalette, in: CGRect(origin: .zero, size: points))
        context.endTransparencyLayer()
        NSGraphicsContext.restoreGraphicsState()
        return context.makeImage()
    }

    static func writePNG(_ image: CGImage, to url: URL) throws {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
    }

    /// Where the glow sits in the icon, as fractions of the shape (y up),
    /// and how far it reaches.
    enum IconGlow: String, CaseIterable {
        case horizon, orb, leak
        var center: CGPoint {
            switch self {
            case .horizon: return CGPoint(x: 0.5, y: -0.12)
            case .orb: return CGPoint(x: 0.5, y: 0.46)
            case .leak: return CGPoint(x: 0.8, y: 0.82)
            }
        }
        var radius: CGFloat {
            switch self {
            case .horizon: return 0.95
            case .orb: return 0.43
            case .leak: return 0.95
            }
        }
    }

    static let iconInk = CGColor(srgbRed: 0x0d / 255, green: 0x0e / 255, blue: 0x10 / 255, alpha: 1)

    /// The app icon: a near-black squircle with a soft, grainy glow of
    /// gradient inside, on the macOS icon grid (an 824 px shape centred in
    /// 1024, with a soft drop shadow).
    static func renderIcon(engine: Engine, to url: URL, glow: IconGlow = .orb) throws {
        let canvas = 1024, shape = 824
        let palette = Presets.resolve("wisteria-disco").palette
        let size = CGSize(width: shape, height: shape)
        let uniforms = Uniforms(t: 7.0, palette: palette, placement: Placement(canvas: size),
                                drawable: size, pxPerPt: 1, style: .clean)
        let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let gradient = render(engine: engine, uniforms: uniforms, width: shape, height: shape),
              let mask = glowMask(size: shape, glow: glow),
              let context = CGContext(
                data: nil, width: canvas, height: canvas, bitsPerComponent: 8, bytesPerRow: 0,
                space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            throw CocoaError(.fileWriteUnknown)
        }
        let inset = CGFloat(canvas - shape) / 2
        let rect = CGRect(x: inset, y: inset + 10, width: CGFloat(shape), height: CGFloat(shape))
        let path = squircle(in: rect)

        // Shadow and body
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: CGColor(gray: 0, alpha: 0.35))
        context.addPath(path)
        context.setFillColor(iconInk)
        context.fillPath()
        context.restoreGState()

        // The glow: the gradient, faded out by a soft radial mask
        context.saveGState()
        context.addPath(path)
        context.clip()
        context.saveGState()
        context.clip(to: rect, mask: mask)
        context.draw(gradient, in: rect)
        context.restoreGState()
        // Film grain over everything
        if let noise = grain(size: shape) {
            context.setBlendMode(.overlay)
            context.setAlpha(0.22)
            context.draw(noise, in: rect)
        }
        context.restoreGState()

        // A hairline edge, brighter at the top, as if lit from above
        context.saveGState()
        context.addPath(path)
        context.setLineWidth(3)
        context.replacePathWithStrokedPath()
        context.clip()
        let edge = CGGradient(colorsSpace: srgb, colors: [
            CGColor(gray: 1, alpha: 0.22), CGColor(gray: 1, alpha: 0.04),
        ] as CFArray, locations: [0, 1])!
        context.drawLinearGradient(edge, start: CGPoint(x: rect.midX, y: rect.maxY),
                                   end: CGPoint(x: rect.midX, y: rect.minY), options: [])
        context.restoreGState()

        guard let image = context.makeImage() else { throw CocoaError(.fileWriteUnknown) }
        try writePNG(image, to: url)
    }

    /// Apple's icon shape: straight sides with continuous corners, each
    /// corner a quarter superellipse, so its curve eases into the sides
    /// (a plain rounded rectangle's corners start abruptly).
    static func squircle(in rect: CGRect, corner: CGFloat = 0.3, exponent n: Double = 4) -> CGPath {
        let r = min(rect.width, rect.height) * corner
        let path = CGMutablePath()
        // Corner centres, counter-clockwise from the top right, with the
        // angle each corner's quarter starts at.
        let corners: [(CGPoint, Double)] = [
            (CGPoint(x: rect.maxX - r, y: rect.maxY - r), 0),
            (CGPoint(x: rect.minX + r, y: rect.maxY - r), .pi / 2),
            (CGPoint(x: rect.minX + r, y: rect.minY + r), .pi),
            (CGPoint(x: rect.maxX - r, y: rect.minY + r), 3 * .pi / 2),
        ]
        let steps = 90
        for (index, (center, start)) in corners.enumerated() {
            for i in 0...steps {
                let t = start + Double(i) / Double(steps) * .pi / 2
                let c = cos(t), s = sin(t)
                let x = pow(abs(c), 2 / n) * (c < 0 ? -1 : 1)
                let y = pow(abs(s), 2 / n) * (s < 0 ? -1 : 1)
                let point = CGPoint(x: center.x + x * r, y: center.y + y * r)
                index == 0 && i == 0 ? path.move(to: point) : path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }

    /// White where the glow is strongest, fading smoothly to black.
    private static func glowMask(size: Int, glow: IconGlow) -> CGImage? {
        guard let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else { return nil }
        context.setFillColor(gray: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: size, height: size))
        let stops = 12
        var colors: [CGColor] = [], locations: [CGFloat] = []
        for i in 0...stops {
            let x = CGFloat(i) / CGFloat(stops)
            let v = 1 - x * x * (3 - 2 * x) // smoothstep falloff
            colors.append(CGColor(gray: v, alpha: 1))
            locations.append(x)
        }
        let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceGray(), colors: colors as CFArray, locations: locations)!
        let s = CGFloat(size)
        let center = CGPoint(x: glow.center.x * s, y: glow.center.y * s)
        context.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                                   endCenter: center, endRadius: glow.radius * s, options: [])
        return context.makeImage()
    }

    private static func grain(size: Int) -> CGImage? {
        var bytes = [UInt8](repeating: 0, count: size * size)
        var state: UInt64 = 0x9E37_79B9_7F4A_7C15
        for i in 0..<bytes.count {
            state ^= state << 13; state ^= state >> 7; state ^= state << 17
            bytes[i] = UInt8(truncatingIfNeeded: state >> 24)
        }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(width: size, height: size, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: size,
                       space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: 0),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    /// GPU time per frame at common display sizes, for `Duskbloom --bench`.
    static func benchmark(engine: Engine) {
        // Panel size, and its pixels per point as Duskbloom renders it when sharp
        let displays: [(Int, Int, CGFloat, String)] = [
            (2560, 1600, 1.78, "MacBook Retina, native"), (1440, 900, 1, "MacBook Retina, 1 px/pt"),
            (2560, 1440, 1, "1440p"), (3440, 1440, 1, "3440×1440 ultrawide"), (5120, 2880, 2, "5K")]
        let palette = Presets.all[0].palette
        for (panelW, panelH, pxPerPt, label) in displays {
            // Styles that render below native resolution
            let scale = min(1, engine.style.maxPixelsPerPoint / pxPerPt)
            let w = Int(CGFloat(panelW) * scale), h = Int(CGFloat(panelH) * scale)
            let size = CGSize(width: w, height: h)
            var total = 0.0
            let frames = 60
            for i in 0..<(frames + 5) {
                let u = Uniforms(t: Double(i), palette: palette, placement: Placement(canvas: size),
                                 drawable: size, pxPerPt: 1, style: engine.style)
                guard let (_, buffer) = engine.renderOffscreen(u, width: w, height: h) else { return }
                if i >= 5 { total += buffer.gpuEndTime - buffer.gpuStartTime }
            }
            let ms = total / Double(frames) * 1000
            print(String(format: "%-26@ %5d×%-5d %.2f ms/frame   %.1f%% of the GPU at 30 fps",
                         label as NSString, w, h, ms, ms * 30 / 10))
        }
    }
}
