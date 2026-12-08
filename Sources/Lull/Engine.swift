import Metal
import QuartzCore

/// Where one display sits on the pattern's canvas, in points.
struct Placement: Equatable {
    var canvas: CGSize
    var offset: CGPoint = .zero
    /// Displays with different seeds show different patterns.
    var seed: Int = 0
}

/// Must match `Uniforms` in the shader: 4-byte fields, same order.
/// Defaults are Grainient's.
struct Uniforms {
    var drawH: Float = 1, pxPerPt: Float = 1
    var canvasW: Float = 1, canvasH: Float = 1
    var offX: Float = 0, offY: Float = 0
    var noiseTime: Float = 0, warpPhase: Float = 0
    var grainSeed: UInt32 = 0
    var colorBalance: Float = 0, warpStrength: Float = 1, warpFrequency: Float = 5, warpAmplitude: Float = 50
    var blendAngle: Float = 0, blendSoftness: Float = 0.05, rotationAmount: Float = 500, noiseScale: Float = 2
    var grainAmount: Float = 0.1, contrast: Float = 1.5, gamma: Float = 1, saturation: Float = 1
    var centerX: Float = 0, centerY: Float = 0, zoom: Float = 0.9
    var c1r: Float = 1, c1g: Float = 1, c1b: Float = 1
    var c2r: Float = 1, c2g: Float = 1, c2b: Float = 1
    var c3r: Float = 1, c3g: Float = 1, c3b: Float = 1
    // Used by the other styles
    var style: UInt32 = 0
    var time: Float = 0
    var bgr: Float = 0, bgg: Float = 0, bgb: Float = 0

    static let timeSpeed = 0.25
    static let warpSpeed = 2.0
    static let noisePeriod = 256.0 // NOISE_PERIOD in the shader
    /// The other styles run on a clock in seconds that turns round every
    /// hour and plays back, so their noise inputs stay small enough for
    /// single precision. The motion is slow, so the turn doesn't show.
    static let pingPongPeriod = 3600.0

    /// `t` is the animation clock (seconds × time speed), in double
    /// precision; the time-driven terms are wrapped here before they're
    /// narrowed to Float.
    init(t: Double, palette: Palette, placement: Placement, drawable: CGSize, pxPerPt: CGFloat, style: Style) {
        drawH = Float(drawable.height)
        self.pxPerPt = Float(pxPerPt)
        canvasW = Float(placement.canvas.width)
        canvasH = Float(placement.canvas.height)
        offX = Float(placement.offset.x)
        offY = Float(placement.offset.y)

        // A seed moves the display to another point in the animation and
        // turns the colour blend, so it shows a different pattern.
        let seed = placement.seed
        let t = t + Double(seed) * 173.0
        blendAngle = Float(seed * 61 % 360)
        grainSeed = UInt32(seed) &* 7919

        noiseTime = Float((t * 0.1 * Double(noiseScale)).truncatingRemainder(dividingBy: Self.noisePeriod))
        warpPhase = Float((t * Self.warpSpeed).truncatingRemainder(dividingBy: 2 * .pi))
        if style != .grainient { grainAmount = 0 }
        self.style = style.index
        let seconds = (t / Self.timeSpeed).truncatingRemainder(dividingBy: 2 * Self.pingPongPeriod)
        time = Float(Self.pingPongPeriod - abs(Self.pingPongPeriod - seconds))
        (bgr, bgg, bgb) = (palette.dark.r, palette.dark.g, palette.dark.b)

        // Each style's colour slots, from the palette
        let colors: [RGB]
        switch style {
        case .grainient, .clean, .softAurora: colors = [palette.light, palette.mid, palette.dark]
        case .aurora: colors = [palette.mid, palette.light, palette.mid]
        // The orb's inside is tinted, like the original's deep blue.
        case .orb: colors = [palette.mid, palette.light, palette.dark.mixed(with: palette.mid, 0.45)]
        case .blinds: colors = [palette.dark, palette.mid, palette.light]
        // Light, mid-tone, and the mid-tone turned towards blue for the cool clouds.
        case .bWall: colors = [palette.light, palette.mid, palette.mid.turned(by: 2.35)]
        }
        if style == .aurora {
            let s = Oklch.stops(colors)
            (c1r, c1g, c1b) = s[0]; (c2r, c2g, c2b) = s[1]; (c3r, c3g, c3b) = s[2]
        } else {
            (c1r, c1g, c1b) = (colors[0].r, colors[0].g, colors[0].b)
            (c2r, c2g, c2b) = (colors[1].r, colors[1].g, colors[1].b)
            (c3r, c3g, c3b) = (colors[2].r, colors[2].g, colors[2].b)
        }
    }
}

/// Owns the GPU pipeline, the animation clock and the palette, shared by
/// every display's wallpaper view.
final class Engine {
    let device: MTLDevice
    let queue: MTLCommandQueue
    private let pipelines: [Style: MTLRenderPipelineState]
    /// What every display draws.
    var style: Style = .grainient
    static let pixelFormat = MTLPixelFormat.bgra8Unorm

    init() throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            throw EngineError.noMetal
        }
        let library = try device.makeLibrary(source: Shader.source, options: MTLCompileOptions())
        var pipelines: [Style: MTLRenderPipelineState] = [:]
        for style in Style.allCases {
            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.vertexFunction = library.makeFunction(name: "vmain")
            descriptor.fragmentFunction = library.makeFunction(name: style.fragmentFunction)
            descriptor.colorAttachments[0].pixelFormat = Self.pixelFormat
            pipelines[style] = try device.makeRenderPipelineState(descriptor: descriptor)
        }
        self.device = device
        self.queue = queue
        self.pipelines = pipelines
    }

    enum EngineError: LocalizedError {
        case noMetal
        var errorDescription: String? { "This Mac doesn't support Metal." }
    }

    // MARK: Clock

    /// Clock value (seconds × speed) as of `runningSince`, or now if stopped.
    private var accumulated: Double = Double.random(in: 0..<600)
    private var runningSince: CFTimeInterval?

    /// The user's speed multiplier.
    var speed: Double = 1 {
        didSet {
            // Fold time so far in at the old rate, so the change doesn't jump.
            guard let since = runningSince else { return }
            let now = CACurrentMediaTime()
            accumulated += (now - since) * Uniforms.timeSpeed * oldValue
            runningSince = now
        }
    }

    var isRunning: Bool { runningSince != nil }

    func setRunning(_ running: Bool) {
        guard running != isRunning else { return }
        if running {
            runningSince = CACurrentMediaTime()
        } else {
            accumulated = clock()
            runningSince = nil
        }
    }

    func clock(at now: CFTimeInterval = CACurrentMediaTime()) -> Double {
        guard let since = runningSince else { return accumulated }
        return accumulated + (now - since) * Uniforms.timeSpeed * speed
    }

    // MARK: Palette

    private static let blendDuration: CFTimeInterval = 1.2
    private var from = Presets.all[0].palette
    private(set) var targetPalette = Presets.all[0].palette
    private var blendStart: CFTimeInterval = 0

    /// Animated changes blend over 1.2 s, from wherever the colours are now
    /// (even mid-blend), as on the portfolio.
    func setPalette(_ palette: Palette, animated: Bool) {
        let now = CACurrentMediaTime()
        from = animated ? self.palette(at: now) : palette
        targetPalette = palette
        blendStart = now
    }

    func palette(at now: CFTimeInterval = CACurrentMediaTime()) -> Palette {
        let p = min(1, max(0, (now - blendStart) / Self.blendDuration))
        let eased = p < 0.5 ? 4 * p * p * p : 1 - pow(-2 * p + 2, 3) / 2
        return from.mixed(with: targetPalette, Float(eased))
    }

    func uniforms(placement: Placement, drawable: CGSize, pxPerPt: CGFloat) -> Uniforms {
        let now = CACurrentMediaTime()
        return Uniforms(t: clock(at: now), palette: palette(at: now), placement: placement,
                        drawable: drawable, pxPerPt: pxPerPt, style: style)
    }

    // MARK: Drawing

    func encode(_ uniforms: Uniforms, into commandBuffer: MTLCommandBuffer, target: MTLTexture) {
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = target
        pass.colorAttachments[0].loadAction = .dontCare
        pass.colorAttachments[0].storeAction = .store
        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass) else { return }
        var u = uniforms
        encoder.setRenderPipelineState(pipelines[Style(index: u.style)]!)
        encoder.setFragmentBytes(&u, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
    }

    /// Renders one frame into a new texture the CPU can read.
    func renderOffscreen(_ uniforms: Uniforms, width: Int, height: Int) -> (MTLTexture, MTLCommandBuffer)? {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: Self.pixelFormat, width: width, height: height, mipmapped: false)
        descriptor.usage = .renderTarget
        descriptor.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: descriptor),
              let commandBuffer = queue.makeCommandBuffer() else { return nil }
        encode(uniforms, into: commandBuffer, target: texture)
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
        return (texture, commandBuffer)
    }
}
