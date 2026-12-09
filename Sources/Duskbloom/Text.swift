import AppKit
import CoreText

// MARK: Fonts

/// The bundled fonts, all from Google Fonts under the SIL Open Font
/// License (see Resources/Fonts), plus the system font.
struct FontChoice: Identifiable {
    enum Kind { case display, mono }

    let id: String
    let name: String
    /// nil for the system font.
    let file: String?
    var kind = Kind.display
    /// Axis values for a variable font, by OpenType tag, such as
    /// ["wght": 800]; empty for a font with one weight.
    var axes: [String: Double] = [:]
}

enum Fonts {
    static let all: [FontChoice] = [
        FontChoice(id: "sf-pro", name: "SF Pro", file: nil),
        FontChoice(id: "bebas-neue", name: "Bebas Neue", file: "BebasNeue-Regular.ttf"),
        FontChoice(id: "anton", name: "Anton", file: "Anton-Regular.ttf"),
        FontChoice(id: "archivo-black", name: "Archivo Black", file: "ArchivoBlack-Regular.ttf"),
        FontChoice(id: "unbounded", name: "Unbounded", file: "Unbounded.ttf", axes: ["wght": 800]),
        FontChoice(id: "syne", name: "Syne", file: "Syne.ttf", axes: ["wght": 800]),
        FontChoice(id: "bungee", name: "Bungee", file: "Bungee-Regular.ttf"),
        FontChoice(id: "instrument-serif", name: "Instrument Serif", file: "InstrumentSerif-Regular.ttf"),
        FontChoice(id: "instrument-serif-italic", name: "Instrument Italic", file: "InstrumentSerif-Italic.ttf"),
        FontChoice(id: "dm-serif-display", name: "DM Serif Display", file: "DMSerifDisplay-Regular.ttf"),
        FontChoice(id: "fraunces-italic", name: "Fraunces Italic", file: "Fraunces-Italic.ttf",
                   axes: ["wght": 700, "opsz": 144, "SOFT": 50, "WONK": 1]),
        FontChoice(id: "caveat-brush", name: "Caveat Brush", file: "CaveatBrush-Regular.ttf"),
        FontChoice(id: "jetbrains-mono", name: "JetBrains Mono", file: "JetBrainsMono.ttf", kind: .mono,
                   axes: ["wght": 800]),
        FontChoice(id: "space-mono", name: "Space Mono", file: "SpaceMono-Bold.ttf", kind: .mono),
        FontChoice(id: "ibm-plex-mono", name: "IBM Plex Mono", file: "IBMPlexMono-Bold.ttf", kind: .mono),
        FontChoice(id: "dm-mono", name: "DM Mono", file: "DMMono-Medium.ttf", kind: .mono),
        FontChoice(id: "major-mono", name: "Major Mono", file: "MajorMonoDisplay-Regular.ttf", kind: .mono),
        FontChoice(id: "vt323", name: "VT323", file: "VT323-Regular.ttf", kind: .mono),
    ]

    /// An OpenType tag such as "wght" as the number Core Text keys axes by.
    private static func tag(_ name: String) -> Int {
        name.utf8.reduce(0) { $0 << 8 | Int($1) }
    }

    /// In the app bundle: Contents/Resources/Fonts. When run from source
    /// (`swift run`): Resources/Fonts in the repository.
    private static let directory: URL = {
        if let bundled = Bundle.main.resourceURL?.appendingPathComponent("Fonts"),
           FileManager.default.fileExists(atPath: bundled.path) {
            return bundled
        }
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Fonts")
    }()

    private static var descriptors: [String: CTFontDescriptor] = [:]

    static func font(_ id: String, size: CGFloat) -> NSFont {
        guard let choice = all.first(where: { $0.id == id }), let file = choice.file else {
            return NSFont.systemFont(ofSize: size, weight: .heavy)
        }
        if descriptors[id] == nil,
           let list = CTFontManagerCreateFontDescriptorsFromURL(directory.appendingPathComponent(file) as CFURL)
            as? [CTFontDescriptor], let first = list.first {
            if choice.axes.isEmpty {
                descriptors[id] = first
            } else {
                let axes = Dictionary(uniqueKeysWithValues: choice.axes.map { (NSNumber(value: tag($0.key)), NSNumber(value: $0.value)) })
                descriptors[id] = CTFontDescriptorCreateCopyWithAttributes(
                    first, [kCTFontVariationAttribute: axes] as CFDictionary)
            }
        }
        guard let descriptor = descriptors[id] else { return NSFont.systemFont(ofSize: size, weight: .heavy) }
        return CTFontCreateWithFontDescriptor(descriptor, size, nil) as NSFont
    }
}

// MARK: Style

struct TextStyle: Codable, Equatable {
    enum Shape: String, Codable, CaseIterable { case square, rectangle }
    enum Colour: String, Codable, CaseIterable { case white, black, palette }
    enum Displays: String, Codable, CaseIterable { case all, main }

    var enabled = false
    var text = "WORK\nWORK\nWORK"
    var fontID = "bebas-neue"
    var shape = Shape.square
    /// Scales the text box: 0.5…1.5.
    var size = 1.0
    var colour = Colour.white
    var opacity = 0.9
    var shadow = true
    var displays = Displays.all
    /// Extra space between letters, in ems: -0.1…0.5.
    var letterSpacing = 0.0
    /// The space between lines, in cap heights: 0…1.5.
    var lineSpacing = 0.32

    static let maxLines = 3

    /// Up to three lines, without blank ones at either end.
    var lines: [String] {
        let all = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }
        var lines = Array(all.prefix(Self.maxLines))
        while lines.last?.isEmpty == true { lines.removeLast() }
        while lines.first?.isEmpty == true { lines.removeFirst() }
        return lines
    }

    func color(for palette: Palette) -> NSColor {
        switch colour {
        case .white: return .white
        case .black: return .black
        case .palette: return palette.light.nsColor
        }
    }
}

/// Reads what an older Duskbloom saved too: anything missing keeps its default.
extension TextStyle {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? enabled
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? text
        fontID = try c.decodeIfPresent(String.self, forKey: .fontID) ?? fontID
        shape = try c.decodeIfPresent(Shape.self, forKey: .shape) ?? shape
        size = try c.decodeIfPresent(Double.self, forKey: .size) ?? size
        colour = try c.decodeIfPresent(Colour.self, forKey: .colour) ?? colour
        opacity = try c.decodeIfPresent(Double.self, forKey: .opacity) ?? opacity
        shadow = try c.decodeIfPresent(Bool.self, forKey: .shadow) ?? shadow
        displays = try c.decodeIfPresent(Displays.self, forKey: .displays) ?? displays
        letterSpacing = try c.decodeIfPresent(Double.self, forKey: .letterSpacing) ?? letterSpacing
        lineSpacing = try c.decodeIfPresent(Double.self, forKey: .lineSpacing) ?? lineSpacing
    }
}

// MARK: Layout

/// Fits the text to a box in the middle of a display: as large as it can
/// be with every line on one line. Lines are spaced on their cap height,
/// like a poster, so all-caps text sits exactly centred.
enum TextLayout {
    static func box(for style: TextStyle, in bounds: CGRect) -> CGRect {
        let scale = CGFloat(style.size)
        var size: CGSize
        switch style.shape {
        case .square:
            let side = min(bounds.width, bounds.height) * 0.42 * scale
            size = CGSize(width: side, height: side)
        case .rectangle:
            let width = min(bounds.width * 0.6 * scale, bounds.width * 0.9)
            size = CGSize(width: width, height: width / 2.6)
        }
        size.height = min(size.height, bounds.height * 0.85)
        return CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2,
                      width: size.width, height: size.height)
    }

    /// Draws into the current (unflipped) graphics context.
    static func draw(_ style: TextStyle, palette: Palette, in bounds: CGRect) {
        let lines = style.lines
        guard style.enabled, !lines.isEmpty, let context = NSGraphicsContext.current?.cgContext else { return }
        let box = box(for: style, in: bounds)

        // Measure at 100 pt, then scale to fit.
        let reference = Fonts.font(style.fontID, size: 100)
        let tracking = CGFloat(style.letterSpacing)
        let widths = lines.map { width(of: $0, font: reference, tracking: tracking) }
        let cap = max(reference.capHeight, 1)
        let gap = cap * CGFloat(style.lineSpacing)
        let height = cap * CGFloat(lines.count) + gap * CGFloat(lines.count - 1)
        let k = min(box.width / max(widths.max() ?? 1, 1), box.height / height)
        let font = Fonts.font(style.fontID, size: 100 * k)
        let color = style.color(for: palette)

        context.saveGState()
        context.textMatrix = .identity
        if style.shadow {
            let dark = style.colour != .black
            context.setShadow(offset: CGSize(width: 0, height: -font.pointSize * 0.02),
                              blur: font.pointSize * 0.12,
                              color: NSColor.black.withAlphaComponent(dark ? 0.28 : 0.12).cgColor)
        }
        let top = box.midY + height * k / 2
        for (i, text) in lines.enumerated() where !text.isEmpty {
            let line = ctLine(text, font: font, color: color, tracking: tracking)
            // Without the space after the last letter, so it stays centred.
            let lineWidth = CTLineGetTypographicBounds(line, nil, nil, nil) - tracking * font.pointSize
            let baseline = top - cap * k - CGFloat(i) * (cap + gap) * k
            context.textPosition = CGPoint(x: box.midX - lineWidth / 2, y: baseline)
            CTLineDraw(line, context)
        }
        context.restoreGState()
    }

    private static func ctLine(_ text: String, font: NSFont, color: NSColor, tracking: CGFloat) -> CTLine {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color.cgColor,
            NSAttributedString.Key(kCTKernAttributeName as String): tracking * font.pointSize,
        ]
        return CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    }

    private static func width(of text: String, font: NSFont, tracking: CGFloat) -> CGFloat {
        let line = ctLine(text, font: font, color: .white, tracking: tracking)
        return max(CTLineGetTypographicBounds(line, nil, nil, nil) - tracking * font.pointSize, 1)
    }
}

/// The text layer over one display's gradient. It's drawn once per change
/// and then only composited, so it costs nothing per frame.
final class TextOverlayView: NSView {
    var style = TextStyle() { didSet { if style != oldValue { refresh() } } }
    var palette = Presets.all[0].palette { didSet { if palette != oldValue { refresh() } } }
    var showsOnThisDisplay = true { didSet { refresh() } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override var isOpaque: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    private func refresh() {
        isHidden = !(style.enabled && showsOnThisDisplay)
        alphaValue = CGFloat(style.opacity)
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        TextLayout.draw(style, palette: palette, in: bounds)
    }
}
