import SwiftUI

struct SettingsThemesView: View {
    private enum Mode: String, CaseIterable, Identifiable {
        case light, dark
        var id: Self { self }
        var colorScheme: ColorScheme { self == .light ? .light : .dark }
    }

    @Binding var theme: String
    let selectAppearance: (ColorScheme) -> Void
    let reloadConfiguration: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @State private var mode = Mode.dark
    @State private var query = ""
    @State private var themes: [ThemePreview] = []
    @State private var editing: ThemeDraft?

    private var pair: (light: String, dark: String) {
        var light = theme
        var dark = theme
        let pattern = #"(?:^|,)\s*(light|dark)\s*:\s*("(?:\\.|[^"\\])*"|[^,]*)"#
        let matches = try? NSRegularExpression(pattern: pattern)
            .matches(in: theme, range: NSRange(theme.startIndex..., in: theme))
        for match in matches ?? [] {
            guard let modeRange = Range(match.range(at: 1), in: theme),
                  let valueRange = Range(match.range(at: 2), in: theme) else { continue }
            let value = theme[valueRange].trimmingCharacters(in: .whitespaces)
            let name = value.hasPrefix("\"")
                ? (try? JSONDecoder().decode(String.self, from: Data(value.utf8))) ?? value
                : value
            if theme[modeRange] == "light" { light = name } else { dark = name }
        }
        return (light, dark)
    }

    var body: some View {
        let selected = mode == .light ? pair.light : pair.dark
        let current = themes.first { $0.id == selected }
        let matches = themes.filter { preview in
            (preview.id == selected || preview.isLight == (mode == .light)) &&
                (query.isEmpty || preview.name.localizedCaseInsensitiveContains(query))
        }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Picker("Appearance", selection: $mode) {
                    ForEach(Mode.allCases) { mode in
                        Text(mode.rawValue.capitalized).tag(mode)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .frame(width: 154)
                Spacer()
                TextField("Find a theme", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 205)
            }
            HStack {
                let currentName = current?.name ?? (selected.isEmpty ? "Default colors" : selected)
                Text(currentName)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Selected theme, \(currentName)")
                Spacer()
                if mode.colorScheme != colorScheme {
                    Button(mode == .light ? "Use Light Appearance" : "Use Dark Appearance") {
                        selectAppearance(mode.colorScheme)
                    }
                    .help("Switch appearance when you apply these settings.")
                }
                if let current, current.file != nil {
                    Button("Edit Theme…") { editing = ThemeDraft(preview: current, isLight: mode == .light, editing: true) }
                }
                Button("New Theme…") { editing = ThemeDraft(preview: current, isLight: mode == .light, editing: false) }
            }

            if matches.isEmpty {
                Text(themes.isEmpty ? "Bundled themes are unavailable." : "No matching themes")
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 164), spacing: 12)], spacing: 12) {
                        ForEach(matches) { preview in
                            Button {
                                select(preview.id)
                            } label: {
                                preview.tile(selected: preview.id == selected)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(preview.name)
                            .accessibilityAddTraits(preview.id == selected ? .isSelected : [])
                        }
                    }
                    .padding(2)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .task {
            mode = colorScheme == .light ? .light : .dark
            themes = await Task.detached(priority: .userInitiated) { ThemePreview.available() }.value
        }
        .sheet(item: $editing) { draft in
            ThemeEditor(draft: draft) { file in
                themes = ThemePreview.available()
                if draft.file == nil {
                    select(file.path)
                } else {
                    reloadConfiguration()
                }
            }
        }
    }

    private func select(_ name: String) {
        selectAppearance(mode.colorScheme)
        guard name != (mode == .light ? pair.light : pair.dark) else { return }
        let light = mode == .light ? name : pair.light
        let dark = mode == .dark ? name : pair.dark
        if light == dark && !light.contains(where: { ",=:".contains($0) }) {
            theme = name
        } else {
            theme = "light:\(encode(light.isEmpty ? name : light)),dark:\(encode(dark.isEmpty ? name : dark))"
        }
    }

    private func encode(_ name: String) -> String {
        guard name.contains(where: { ",\"".contains($0) }) else { return name }
        let escaped = name.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }
}

struct ThemePreview: Identifiable, Sendable {
    let name: String
    let background: UInt32
    let foreground: UInt32
    let colors: [String: UInt32]
    let file: URL?

    var id: String { file?.path ?? name }
    var palette: [UInt32] { (0...7).compactMap { colors["palette\($0)"] } }
    var isLight: Bool {
        let red = Double((background >> 16) & 255)
        let green = Double((background >> 8) & 255)
        let blue = Double(background & 255)
        return 0.2126 * red + 0.7152 * green + 0.0722 * blue > 128
    }

    static var customDirectory: URL {
        SettingsOverrides.configLocation.deletingLastPathComponent().appending(path: "Themes")
    }

    static func available() -> [Self] {
        let environmentPath = ProcessInfo.processInfo.environment["GHOSTTY_RESOURCES_DIR"]
            .map { URL(fileURLWithPath: $0, isDirectory: true).appending(path: "themes") }
        let bundlePath = Bundle.main.resourceURL?.appending(path: "ghostty/themes")
        let bundled = [environmentPath, bundlePath].compactMap { $0 }.lazy
            .compactMap { files(in: $0) }.first ?? []
        let custom = files(in: customDirectory) ?? []
        let previews = bundled.compactMap { Self(file: $0, custom: false) }
            + custom.compactMap { Self(file: $0, custom: true) }
        return previews.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static func files(in directory: URL) -> [URL]? {
        try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil,
                                                      options: .skipsHiddenFiles)
    }

    private init?(file: URL, custom: Bool) {
        guard let contents = try? String(contentsOf: file, encoding: .utf8) else { return nil }
        var colors: [String: UInt32] = [:]
        for line in contents.split(separator: "\n") {
            let parts = line.split(separator: "=", maxSplits: 2)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            guard let key = parts.first, let last = parts.last else { continue }
            let hex = last.hasPrefix("#") ? String(last.dropFirst()) : last
            guard hex.count == 6, let color = UInt32(hex, radix: 16) else { continue }
            if parts.count == 2 {
                colors[key] = color
            } else if key == "palette" {
                colors["palette\(parts[1])"] = color
            }
        }
        guard let background = colors["background"], let foreground = colors["foreground"] else { return nil }
        self.name = file.lastPathComponent
        self.background = background
        self.foreground = foreground
        self.colors = colors
        self.file = custom ? file : nil
    }

    func tile(selected: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            terminalPreview
                .accessibilityHidden(true)
            HStack(spacing: 6) {
                Text(name)
                    .font(.callout.weight(selected ? .semibold : .medium))
                    .lineLimit(1)
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.semibold))
                }
            }
            .padding(.horizontal, 2)
            .foregroundStyle(.primary)
        }
        .padding(8)
        .background(selected ? SettingsChrome.selection : SettingsChrome.panel,
                    in: RoundedRectangle(cornerRadius: 13))
        .overlay {
            RoundedRectangle(cornerRadius: 13)
                .strokeBorder(selected ? Color.primary.opacity(0.65) : SettingsChrome.border,
                              lineWidth: selected ? 1.5 : 1)
        }
        .contentShape(Rectangle())
    }

    private var terminalPreview: some View {
        let ink = Self.color(foreground)
        return VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 6) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ink)

                Text("~/")
                    .font(.system(.callout, design: .monospaced).weight(.medium))
                    .foregroundStyle(colors["selection-foreground"].map(Self.color) ?? ink)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(colors["selection-background"].map(Self.color) ?? ink.opacity(0.14),
                                in: RoundedRectangle(cornerRadius: 4))

                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Self.color(colors["cursor-color"] ?? foreground))
                    .frame(width: 6, height: 13)
            }

            HStack(spacing: 4) {
                ForEach(palette.indices, id: \.self) { index in
                    Circle()
                        .fill(Self.color(palette[index]))
                        .overlay { Circle().strokeBorder(ink.opacity(0.25)) }
                        .frame(width: 11, height: 11)
                }
            }
            .frame(height: 11)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
        .background(Self.color(background), in: RoundedRectangle(cornerRadius: 7))
        .overlay {
            RoundedRectangle(cornerRadius: 7).strokeBorder(ink.opacity(0.13))
        }
    }

    static func color(_ value: UInt32) -> Color {
        Color(
            red: Double((value >> 16) & 255) / 255,
            green: Double((value >> 8) & 255) / 255,
            blue: Double(value & 255) / 255
        )
    }
}
