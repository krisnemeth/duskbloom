import AppKit
import SwiftUI

/// The text style being edited; every change shows on the desktop at once.
final class TextSettingsModel: ObservableObject {
    @Published var style: TextStyle {
        didSet { if style != oldValue { onChange(style) } }
    }
    private let onChange: (TextStyle) -> Void

    init(style: TextStyle, onChange: @escaping (TextStyle) -> Void) {
        self.style = style
        self.onChange = onChange
    }
}

struct TextSettingsView: View {
    @ObservedObject var model: TextSettingsModel

    /// Keeps the text to three lines as it's typed.
    private var text: Binding<String> {
        Binding(
            get: { model.style.text },
            set: { model.style.text = $0.components(separatedBy: .newlines)
                .prefix(TextStyle.maxLines).joined(separator: "\n") })
    }

    var body: some View {
        Form {
            Section {
                Toggle("Show text on the wallpaper", isOn: $model.style.enabled)
            }

            Section {
                TextEditor(text: text)
                    .font(.system(size: 15, weight: .medium))
                    .frame(height: 72)
                    .scrollContentBackground(.hidden)
            } header: {
                Text("Text")
            } footer: {
                Text("Up to three lines. Each line stays on one line; the text grows to fill its box.")
                    .foregroundStyle(.secondary)
            }

            Section("Font") {
                fontGrid(.display)
            }

            Section("Monospace") {
                fontGrid(.mono)
            }

            Section("Spacing") {
                LabeledContent("Letters") {
                    HStack {
                        Slider(value: $model.style.letterSpacing, in: -0.1...0.5)
                        resetButton(model.style.letterSpacing != 0) { model.style.letterSpacing = 0 }
                    }
                }
                LabeledContent("Lines") {
                    HStack {
                        Slider(value: $model.style.lineSpacing, in: 0...1.5)
                        resetButton(model.style.lineSpacing != TextStyle().lineSpacing) {
                            model.style.lineSpacing = TextStyle().lineSpacing
                        }
                    }
                }
            }

            Section("Layout") {
                Picker("Shape", selection: $model.style.shape) {
                    Text("Square").tag(TextStyle.Shape.square)
                    Text("Rectangle").tag(TextStyle.Shape.rectangle)
                }
                .pickerStyle(.segmented)
                LabeledContent("Size") {
                    Slider(value: $model.style.size, in: 0.5...1.5)
                }
                Picker("Show on", selection: $model.style.displays) {
                    Text("All Displays").tag(TextStyle.Displays.all)
                    Text("Main Display").tag(TextStyle.Displays.main)
                }
            }

            Section("Look") {
                Picker("Colour", selection: $model.style.colour) {
                    Text("White").tag(TextStyle.Colour.white)
                    Text("Black").tag(TextStyle.Colour.black)
                    Text("From Palette").tag(TextStyle.Colour.palette)
                }
                .pickerStyle(.segmented)
                LabeledContent("Opacity") {
                    Slider(value: $model.style.opacity, in: 0.15...1)
                }
                Toggle("Soft shadow", isOn: $model.style.shadow)
            }
            .disabled(!model.style.enabled)
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }
}

extension TextSettingsView {
    private func fontGrid(_ kind: FontChoice.Kind) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(Fonts.all.filter { $0.kind == kind }) { font in
                FontTile(font: font, selected: model.style.fontID == font.id) {
                    model.style.fontID = font.id
                }
            }
        }
        .padding(.vertical, 4)
    }

    /// Puts a slider back to its default; hidden while it's there.
    private func resetButton(_ visible: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "arrow.counterclockwise")
        }
        .buttonStyle(.borderless)
        .help("Reset")
        .opacity(visible ? 1 : 0)
        .disabled(!visible)
    }
}

private struct FontTile: View {
    let font: FontChoice
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text("Aa")
                    .font(Font(Fonts.font(font.id, size: 24) as CTFont))
                    .frame(height: 30)
                Text(font.name)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(selected ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.04)))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 1.5))
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(font.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The text settings window. There's only ever one.
final class TextSettingsWindowController: NSWindowController, NSWindowDelegate {
    private(set) var model: TextSettingsModel!

    convenience init(model: TextSettingsModel) {
        let window = NSWindow(contentViewController: NSHostingController(rootView: TextSettingsView(model: model)))
        window.title = "Wallpaper Text"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        self.init(window: window)
        self.model = model
        window.delegate = self
    }

    func present() {
        NSApp.activate(ignoringOtherApps: true)
        if window?.isVisible != true { window?.center() }
        window?.makeKeyAndOrderFront(nil)
    }
}
