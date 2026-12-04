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
    static func still(engine: Engine, screen: NSScreen, placement: Placement, grain: Bool,
                      text: TextStyle, showText: Bool) -> CGImage? {
        still(engine: engine, size: screen.frame.size, placement: placement, pxPerPt: screen.backingScaleFactor,
              grain: grain, text: text, showText: showText)
    }

    /// A still of `size` points at `pxPerPt` pixels per point.
    static func still(engine: Engine, size points: CGSize, placement: Placement, pxPerPt scale: CGFloat,
                      grain: Bool, text: TextStyle, showText: Bool) -> CGImage? {
        let width = Int(points.width * scale), height = Int(points.height * scale)
        let uniforms = engine.uniforms(placement: placement, drawable: CGSize(width: width, height: height),
                                       pxPerPt: scale, grain: grain)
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

    /// The app icon: a gradient squircle on the macOS icon grid (an 824 pt
    /// shape centred in 1024, with a soft drop shadow).
    static func renderIcon(engine: Engine, to url: URL) throws {
        let canvas = 1024, shape = 824
        let palette = Presets.resolve("wisteria-disco").palette
        let size = CGSize(width: shape, height: shape)
        let uniforms = Uniforms(t: 7.0, palette: palette, placement: Placement(canvas: size),
                                drawable: size, pxPerPt: 1, grain: false)
        guard let gradient = render(engine: engine, uniforms: uniforms, width: shape, height: shape),
              let context = CGContext(
                data: nil, width: canvas, height: canvas, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            throw CocoaError(.fileWriteUnknown)
        }
        let inset = CGFloat(canvas - shape) / 2
        let rect = CGRect(x: inset, y: inset + 10, width: CGFloat(shape), height: CGFloat(shape))
        let path = CGPath(roundedRect: rect, cornerWidth: 185, cornerHeight: 185, transform: nil)

        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -10), blur: 28,
                          color: CGColor(gray: 0, alpha: 0.35))
        context.addPath(path)
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.fillPath()
        context.restoreGState()

        context.saveGState()
        context.addPath(path)
        context.clip()
        context.draw(gradient, in: rect)
        context.restoreGState()

        guard let image = context.makeImage() else { throw CocoaError(.fileWriteUnknown) }
        try writePNG(image, to: url)
    }

    /// GPU time per frame at common display sizes, for `Drift --bench`.
    static func benchmark(engine: Engine) {
        let sizes = [(2560, 1600, "MacBook Retina, native"), (1440, 900, "MacBook Retina, 1 px/pt"),
                     (2560, 1440, "1440p"), (3440, 1440, "3440×1440 ultrawide"), (5120, 2880, "5K")]
        let palette = Presets.all[0].palette
        for (w, h, label) in sizes {
            let size = CGSize(width: w, height: h)
            var total = 0.0
            let frames = 60
            for i in 0..<(frames + 5) {
                let u = Uniforms(t: Double(i), palette: palette, placement: Placement(canvas: size),
                                 drawable: size, pxPerPt: 1, grain: true)
                guard let (_, buffer) = engine.renderOffscreen(u, width: w, height: h) else { return }
                if i >= 5 { total += buffer.gpuEndTime - buffer.gpuStartTime }
            }
            let ms = total / Double(frames) * 1000
            print(String(format: "%-26@ %5d×%-5d %.2f ms/frame   %.1f%% of the GPU at 30 fps",
                         label as NSString, w, h, ms, ms * 30 / 10))
        }
    }
}
