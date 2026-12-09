import AppKit
import QuartzCore

/// A borderless window at the desktop's level on one display: under the
/// desktop icons and every app window, on every Space, ignoring the mouse.
/// It holds the gradient and, above it, the text.
final class WallpaperWindow: NSWindow {
    let wallpaperView: WallpaperView
    let textView: TextOverlayView
    let screenID: CGDirectDisplayID?

    init(screen: NSScreen, engine: Engine) {
        screenID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
        let bounds = NSRect(origin: .zero, size: screen.frame.size)
        wallpaperView = WallpaperView(engine: engine, frame: bounds)
        if let id = screenID, let native = Self.nativePixelWidth(of: id) {
            wallpaperView.nativePixelsPerPoint = CGFloat(native) / screen.frame.width
        }
        textView = TextOverlayView(frame: bounds)
        super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        ignoresMouseEvents = true
        isOpaque = true
        hasShadow = false
        backgroundColor = .black
        isReleasedWhenClosed = false
        animationBehavior = .none

        let root = NSView(frame: bounds)
        root.wantsLayer = true
        for view in [wallpaperView, textView] as [NSView] {
            view.autoresizingMask = [.width, .height]
            root.addSubview(view)
        }
        contentView = root
        setFrame(screen.frame, display: false)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// The panel's physical width in pixels. With a scaled resolution
    /// ("looks like 1680 × 1050" on a 2560-pixel panel), macOS renders at
    /// twice the point size and shrinks the result to fit the panel, so
    /// drawing more pixels than the panel has is wasted.
    static func nativePixelWidth(of id: CGDirectDisplayID) -> Int? {
        let options = [kCGDisplayShowDuplicateLowResolutionModes: kCFBooleanTrue] as CFDictionary
        guard let modes = CGDisplayCopyAllDisplayModes(id, options) as? [CGDisplayMode] else { return nil }
        let nativeFlag: UInt32 = 0x0200_0000 // kDisplayModeNativeFlag
        return modes.filter { $0.ioFlags & nativeFlag != 0 }.map(\.pixelWidth).max()
    }
}

/// Draws the gradient into a CAMetalLayer, paced by the display's own
/// display link: it wakes only for the frames it draws, at the frame rate
/// asked for, in step with the display's refresh.
final class WallpaperView: NSView {
    private let engine: Engine
    private let metalLayer = CAMetalLayer()
    private var displayLink: CADisplayLink?

    /// The panel's physical pixels per point, if known; see
    /// `WallpaperWindow.nativePixelWidth(of:)`.
    var nativePixelsPerPoint: CGFloat?
    var placement = Placement(canvas: CGSize(width: 1, height: 1)) { didSet { if placement != oldValue { redrawIfPaused() } } }
    var sharp = true { didSet { updateDrawableSize() } }
    /// The style's own limit; see `Style.maxPixelsPerPoint`.
    var maxPixelsPerPoint: CGFloat = .infinity { didSet { updateDrawableSize() } }
    var fps = 30 { didSet { applyFrameRate() } }
    var isPaused = true { didSet { displayLink?.isPaused = isPaused } }

    init(engine: Engine, frame: NSRect) {
        self.engine = engine
        super.init(frame: frame)
        wantsLayer = true
        metalLayer.device = engine.device
        metalLayer.pixelFormat = Engine.pixelFormat
        metalLayer.framebufferOnly = true
        metalLayer.isOpaque = true
        // The shader's colours are sRGB, as in a browser.
        metalLayer.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        metalLayer.magnificationFilter = .linear
        metalLayer.maximumDrawableCount = 2
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func makeBackingLayer() -> CALayer { metalLayer }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        displayLink?.invalidate()
        displayLink = nil
        guard window != nil else { return }
        let link = displayLink(target: self, selector: #selector(step))
        link.isPaused = isPaused
        link.add(to: .main, forMode: .common)
        displayLink = link
        applyFrameRate()
        updateDrawableSize()
    }

    private func applyFrameRate() {
        let rate = Float(fps)
        displayLink?.preferredFrameRateRange = CAFrameRateRange(minimum: rate / 2, maximum: rate, preferred: rate)
    }

    override func layout() {
        super.layout()
        updateDrawableSize()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        updateDrawableSize()
    }

    /// Drawable pixels per point: the panel's real resolution when sharp
    /// (never more than the backing store), otherwise one per point.
    private var pixelsPerPoint: CGFloat {
        let backing = window?.backingScaleFactor ?? 2
        let full = sharp ? min(backing, max(1, nativePixelsPerPoint ?? backing)) : 1
        return min(full, maxPixelsPerPoint)
    }

    private func updateDrawableSize() {
        let scale = pixelsPerPoint
        metalLayer.contentsScale = window?.backingScaleFactor ?? 2
        let size = CGSize(width: max(1, (bounds.width * scale).rounded()),
                          height: max(1, (bounds.height * scale).rounded()))
        if metalLayer.drawableSize != size {
            metalLayer.drawableSize = size
            redrawIfPaused()
        }
    }

    @objc private func step(_ link: CADisplayLink) {
        render()
        if Self.debug { countFrame() }
    }

    // `DUSKBLOOM_DEBUG=1` logs each display's real frame rate.
    private static let debug = ProcessInfo.processInfo.environment["DUSKBLOOM_DEBUG"] != nil
    private var frames = 0
    private var countStart = CACurrentMediaTime()

    private func countFrame() {
        frames += 1
        let elapsed = CACurrentMediaTime() - countStart
        guard elapsed >= 5 else { return }
        FileHandle.standardError.write(String(format: "%@: %.1f fps, drawable %.0f×%.0f\n",
                     window?.screen?.localizedName ?? "?", Double(frames) / elapsed,
                     metalLayer.drawableSize.width, metalLayer.drawableSize.height).data(using: .utf8)!)
        frames = 0
        countStart = CACurrentMediaTime()
    }

    /// While paused, the last frame stays on screen; redraw after changes.
    func redrawIfPaused() {
        if isPaused, window != nil { render() }
    }

    func render() {
        guard let drawable = metalLayer.nextDrawable(),
              let commandBuffer = engine.queue.makeCommandBuffer() else { return }
        let size = metalLayer.drawableSize
        let uniforms = engine.uniforms(placement: placement, drawable: size,
                                       pxPerPt: size.width / max(bounds.width, 1))
        engine.encode(uniforms, into: commandBuffer, target: drawable.texture)
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
