import SwiftUI

struct SettingsOption: Decodable, Identifiable {
    enum Kind: String, Decodable {
        case boolean, integer, decimal, choice, text, syntax
    }

    let key: String
    let kind: Kind
    let choices: [String]
    let help: String
    let formatted: String

    var id: String { key }

    var isAvailableOnMacOS: Bool {
        !key.hasPrefix("gtk-") && !Self.otherPlatforms.contains(key)
    }

    private static let otherPlatforms: Set<String> = [
        "app-notifications", "async-backend", "class", "language", "quit-after-last-window-closed-delay",
        "window-show-tab-bar", "window-subtitle", "window-titlebar-background", "window-titlebar-foreground",
        "x11-instance-name",
    ]

    var value: String {
        let prefix = "\(key) = "
        return formatted.split(separator: "\n")
            .filter { $0.hasPrefix(prefix) }
            .map { $0.dropFirst(prefix.count) }
            .joined(separator: "\n")
    }
}

struct SettingsConfigurationView: View {
    let options: [SettingsOption]
    @Binding var draft: [String: String]
    @State private var query = ""
    @State private var selection: String?
    @FocusState private var optionsFocused: Bool

    private var matches: [SettingsOption] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return options.filter { option in
            term.isEmpty || option.key.localizedCaseInsensitiveContains(term) ||
                option.help.localizedCaseInsensitiveContains(term)
        }
    }

    var body: some View {
        let results = matches
        let activeOption = results.first { $0.key == selection } ?? results.first
        HStack(spacing: 0) {
            VStack(spacing: 8) {
                TextField("Find a setting", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal, 10)
                if results.isEmpty {
                    Text(options.isEmpty ? "Configuration unavailable" : "No matching settings")
                        .foregroundStyle(.secondary)
                        .padding(8)
                    Spacer()
                } else {
                    optionList(results, selectedKey: activeOption?.key)
                }
            }
            .frame(width: 245)

            Divider()

            if let option = activeOption {
                detail(option)
                    .id(option.key)
            } else {
                Spacer()
            }
        }
    }

    private func optionList(_ results: [SettingsOption], selectedKey: String?) -> some View {
        ScrollViewReader { scroll in
            focusableOptions {
                LazyVStack(spacing: 2) {
                    ForEach(results) { option in
                        let selected = option.key == selectedKey
                        Button {
                            selection = option.key
                        } label: {
                            HStack {
                                Text(option.key)
                                    .font(.system(.caption, design: .monospaced))
                                Spacer(minLength: 4)
                                if draft[option.key] != nil {
                                    Image(systemName: "pencil")
                                        .foregroundStyle(.secondary)
                                        .accessibilityLabel("Overridden")
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .foregroundStyle(.primary)
                            .background(selected ? SettingsChrome.selection : .clear,
                                        in: RoundedRectangle(cornerRadius: 6))
                            .overlay {
                                if selected && optionsFocused {
                                    RoundedRectangle(cornerRadius: 6).strokeBorder(.primary.opacity(0.55))
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .id(option.key)
                    }
                }
                .padding(.horizontal, 8)
            }
            .onMoveCommand { direction in
                guard direction == .up || direction == .down else { return }
                let current = results.firstIndex { $0.key == selectedKey } ?? 0
                let next = current + (direction == .up ? -1 : 1)
                guard results.indices.contains(next) else { return }
                selection = results[next].key
                scroll.scrollTo(results[next].key)
            }
        }
    }

    @ViewBuilder
    private func focusableOptions<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        let scroll = ScrollView(content: content)
        if #available(macOS 14, *) {
            scroll
                .focusable()
                .focused($optionsFocused)
                .focusEffectDisabled()
        } else {
            scroll
        }
    }

    private func detail(_ option: SettingsOption) -> some View {
        let value = Binding {
            draft[option.key] ?? option.value
        } set: {
            draft[option.key] = $0
        }

        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(option.key)
                    .font(.system(.headline, design: .monospaced))
                    .textSelection(.enabled)
                    .accessibilityAddTraits(.isHeader)

                editor(option, value: value)

                HStack {
                    Button("Use file value") { draft.removeValue(forKey: option.key) }
                        .disabled(draft[option.key] == nil)
                    Button("Use built-in default") { draft[option.key] = "" }
                        .disabled(draft[option.key] == "")
                }

                if draft[option.key] == "" {
                    Text("This override resets the setting to its built-in default.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !option.help.isEmpty {
                    Divider()
                    Text(option.help)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func editor(_ option: SettingsOption, value: Binding<String>) -> some View {
        switch option.kind {
        case .boolean where !value.wrappedValue.isEmpty:
            Toggle("Enabled", isOn: Binding {
                value.wrappedValue == "true"
            } set: {
                value.wrappedValue = $0 ? "true" : "false"
            })
            .toggleStyle(.switch)
            .tint(SettingsChrome.controlTint)
        case .boolean, .choice:
            let choices = option.kind == .boolean ? ["true", "false"] : option.choices
            Picker("Value", selection: value) {
                if !choices.contains(value.wrappedValue) {
                    Text(value.wrappedValue.isEmpty ? "Default" : value.wrappedValue).tag(value.wrappedValue)
                }
                ForEach(choices, id: \.self) { choice in
                    Text(choice).tag(choice)
                }
            }
        case .integer, .decimal:
            TextField(option.kind == .integer ? "Integer" : "Number", text: value)
                .font(.body.monospaced())
                .textFieldStyle(.roundedBorder)
        case .text:
            TextField("Value", text: value)
                .textFieldStyle(.roundedBorder)
        case .syntax:
            VStack(alignment: .leading, spacing: 5) {
                Text("Value, one entry per line")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextEditor(text: value)
                    .font(.body.monospaced())
                    .frame(minHeight: 72, maxHeight: 160)
                    .border(.quaternary)
                    .accessibilityLabel("Configuration value")
            }
        }
    }
}
