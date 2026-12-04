import AppKit
import SwiftUI

/// A custom palette being made or edited. Every change shows on the
/// desktop at once; nothing is kept until it's saved.
final class CustomColorsModel: ObservableObject {
    @Published var name = ""
    @Published var palette: Palette {
        didSet { if palette != oldValue { onPreview(palette) } }
    }
    /// The saved preset being edited, or nil for a new one.
    @Published private(set) var editingID: String?

    var onPreview: (Palette) -> Void = { _ in }
    var onSave: (Preset) -> Void = { _ in }
    var onDelete: (String) -> Void = { _ in }
    var onCancel: () -> Void = {}

    init(palette: Palette) { self.palette = palette }

    func start(name: String, palette: Palette, editing id: String?) {
        self.name = name
        editingID = id
        self.palette = palette
    }

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    func save() {
        guard !trimmedName.isEmpty else { return }
        onSave(Preset(id: editingID ?? "custom-\(UUID().uuidString.prefix(8).lowercased())",
                      name: trimmedName, palette: palette))
    }
}

struct CustomColorsView: View {
    @ObservedObject var model: CustomColorsModel

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(LinearGradient(
                            colors: [model.palette.light, model.palette.mid, model.palette.dark].map { Color(nsColor: $0.nsColor) },
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(height: 64)
                        .listRowInsets(EdgeInsets())
                }

                Section {
                    TextField("Name", text: $model.name, prompt: Text("My palette"))
                }

                Section {
                    ColorRow(title: "Light", color: $model.palette.light)
                    ColorRow(title: "Mid-tone", color: $model.palette.mid)
                    ColorRow(title: "Dark", color: $model.palette.dark)
                } footer: {
                    Text("Every style uses all three: the light colour for highlights, the mid-tone for most of the picture, the dark one for depth and backgrounds.")
                        .foregroundStyle(.secondary)
                }

                Section {
                    Picker("Start from", selection: Binding<String>(
                        get: { "" },
                        set: { id in
                            if let preset = Presets.all.first(where: { $0.id == id }) { model.palette = preset.palette }
                        })) {
                        Text("Choose a palette…").tag("")
                        ForEach(Presets.all, id: \.id) { preset in
                            Text(preset.name).tag(preset.id)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)

            HStack {
                if let id = model.editingID {
                    Button("Delete", role: .destructive) { model.onDelete(id) }
                }
                Spacer()
                Button("Cancel", role: .cancel) { model.onCancel() }
                    .keyboardShortcut(.cancelAction)
                Button(model.editingID == nil ? "Add" : "Save") { model.save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(model.trimmedName.isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 18)
        }
        .frame(width: 360)
        .fixedSize()
    }
}

/// A colour as a hex field and a colour well, kept in step.
private struct ColorRow: View {
    let title: String
    @Binding var color: RGB
    @State private var text = ""
    @FocusState private var editing: Bool

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 10) {
                TextField(title, text: $text)
                    .labelsHidden()
                    .font(.system(.body, design: .monospaced))
                    .multilineTextAlignment(.trailing)
                    .frame(width: 84)
                    .focused($editing)
                    .onSubmit { commit() }
                    .onChange(of: text) { _, value in
                        // Apply as soon as it's a whole colour.
                        if let rgb = Self.parse(value), rgb != color { color = rgb }
                    }
                    .onChange(of: editing) { _, now in if !now { commit() } }
                ColorPicker(title, selection: Binding(
                    get: { Color(nsColor: color.nsColor) },
                    set: { color = RGB(NSColor($0)) }), supportsOpacity: false)
                    .labelsHidden()
            }
        }
        .onAppear { text = color.hex.uppercased() }
        .onChange(of: color) { _, value in
            if !editing || Self.parse(text) != value { text = value.hex.uppercased() }
        }
    }

    /// Back to the colour's own hex if what's typed isn't one.
    private func commit() { text = color.hex.uppercased() }

    /// "#RRGGBB", "RRGGBB" or "#RGB".
    static func parse(_ value: String) -> RGB? {
        var hex = value.trimmingCharacters(in: .whitespaces)
        if hex.hasPrefix("#") { hex.removeFirst() }
        guard hex.allSatisfy(\.isHexDigit) else { return nil }
        if hex.count == 3 { hex = hex.map { "\($0)\($0)" }.joined() }
        return hex.count == 6 ? RGB(hex) : nil
    }
}

final class CustomColorsWindowController: NSWindowController, NSWindowDelegate {
    let model: CustomColorsModel
    /// Called when the window is closed without saving.
    var onDismiss: () -> Void = {}
    private var finished = false

    init(model: CustomColorsModel) {
        self.model = model
        let window = NSWindow(contentViewController: NSHostingController(rootView: CustomColorsView(model: model)))
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func present(title: String) {
        finished = false
        window?.title = title
        NSApp.activate(ignoringOtherApps: true)
        if window?.isVisible != true { window?.center() }
        window?.makeKeyAndOrderFront(nil)
    }

    /// Closes without counting as a cancel.
    func finish() {
        finished = true
        close()
    }

    func windowWillClose(_ notification: Notification) {
        if !finished { finished = true; onDismiss() }
    }
}
