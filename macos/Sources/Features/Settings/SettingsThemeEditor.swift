import SwiftUI

struct ThemeDraft: Identifiable {
    let id = UUID()
    let file: URL?
    var name: String
    var colors: [String: UInt32]

    static let terminalColors = [
        "background", "foreground", "cursor-color", "cursor-text", "selection-background", "selection-foreground"
    ]
    static let ansiColors: [UInt32] = [
        0x1d1f21, 0xcc6666, 0xb5bd68, 0xf0c674, 0x81a2be, 0xb294bb, 0x8abeb7, 0xc5c8c6,
        0x666666, 0xd54e53, 0xb9ca4a, 0xe7c547, 0x7aa6da, 0xc397d8, 0x70c0b1, 0xffffff,
    ]

    init(preview: ThemePreview?, isLight: Bool, editing: Bool) {
        file = editing ? preview?.file : nil
        name = editing ? preview?.name ?? "" : ""
        let background: UInt32 = preview?.background ?? (isLight ? 0xf6f6f6 : 0x222222)
        let foreground: UInt32 = preview?.foreground ?? (isLight ? 0x202020 : 0xeeeeee)
        colors = [
            "background": background,
            "foreground": foreground,
            "cursor-color": foreground,
            "cursor-text": background,
            "selection-background": foreground,
            "selection-foreground": background,
        ]
        for (index, color) in Self.ansiColors.enumerated() { colors["palette\(index)"] = color }
        for key in colors.keys {
            if let color = preview?.colors[key] { colors[key] = color }
        }
    }

    func save() throws -> URL {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty, !cleanName.hasPrefix("."),
              cleanName.rangeOfCharacter(from: CharacterSet(charactersIn: "/:,=").union(.controlCharacters)) == nil
        else {
            throw SaveError.invalidName
        }

        let directory = ThemePreview.customDirectory
        let destination = file ?? directory.appending(path: cleanName)
        let rows = Self.terminalColors.map { "\($0) = \(hex($0))" }
            + Self.ansiColors.indices.map { "palette = \($0)=\(hex("palette\($0)"))" }
        let data = Data((rows.joined(separator: "\n") + "\n").utf8)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: destination, options: file == nil ? .withoutOverwriting : .atomic)
        return destination
    }

    private func hex(_ key: String) -> String { String(format: "#%06x", colors[key] ?? 0) }

    private enum SaveError: LocalizedError {
        case invalidName
        var errorDescription: String? { "Enter a theme name without a leading dot or any of these characters: / : , =" }
    }
}

struct ThemeEditor: View {
    @State var draft: ThemeDraft
    let onSave: (URL) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(draft.file == nil ? "New Theme" : "Edit Theme")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Form {
                TextField("Name", text: $draft.name)
                    .accessibilityLabel("Theme name")
                    .disabled(draft.file != nil)

                Section("Terminal colors") {
                    ForEach(ThemeDraft.terminalColors, id: \.self) { key in
                        ColorPicker(key.replacingOccurrences(of: "-", with: " ").capitalized,
                                    selection: binding(for: key), supportsOpacity: false)
                    }
                }

                Section("ANSI colors") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), alignment: .leading) {
                        ForEach(ThemeDraft.ansiColors.indices, id: \.self) { index in
                            HStack(spacing: 4) {
                                ColorPicker("ANSI \(index)", selection: binding(for: "palette\(index)"), supportsOpacity: false)
                                    .labelsHidden()
                                    .accessibilityLabel("ANSI color \(index)")
                                Text(index.formatted())
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                }
            }
            .formStyle(.grouped)
            if let error {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.red)
            }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    do {
                        onSave(try draft.save())
                        dismiss()
                    } catch {
                        self.error = error.localizedDescription
                    }
                }
                .buttonStyle(.bordered)
                .tint(SettingsChrome.controlTint)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 420, height: 515)
    }

    private func binding(for key: String) -> Binding<Color> {
        Binding {
            ThemePreview.color(draft.colors[key] ?? 0)
        } set: { value in
            guard let rgb = NSColor(value).usingColorSpace(.sRGB) else { return }
            let red = UInt32((Double(rgb.redComponent).clamped(to: 0...1) * 255).rounded())
            let green = UInt32((Double(rgb.greenComponent).clamped(to: 0...1) * 255).rounded())
            let blue = UInt32((Double(rgb.blueComponent).clamped(to: 0...1) * 255).rounded())
            draft.colors[key] = red << 16 | green << 8 | blue
        }
    }
}
