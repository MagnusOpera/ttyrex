import SwiftUI
import GhosttyKit

enum SettingsOverrides {
    private static let key = "settings.configuration"

    static var saved: [String: String] {
        UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
    }

    static var configLocation: URL {
        URL.applicationSupportDirectory
            .appending(path: Bundle.main.bundleIdentifier ?? "com.pchalamet.ttyrex")
            .appending(path: "Settings")
    }

    static func source(_ overrides: [String: String]) -> String {
        overrides.keys.sorted().flatMap { key in
            let value = overrides[key] ?? ""
            let entries = value.isEmpty ? [""] : [""] + value.components(separatedBy: "\n")
            return entries.map { value in
                // Preserve spaces and literal quotes through the config file parser.
                let quoted = value.isEmpty ? "" : "\"\(value)\""
                return "\(key) = \(quoted)\n"
            }
        }.joined()
    }

    static func save(_ overrides: [String: String]) throws {
        let source = source(overrides)
        guard !source.utf8.contains(0),
              !source.utf8.contains(13),
              source.split(separator: "\n").allSatisfy({ $0.utf8.count <= 4094 }) else {
            throw SettingsError.invalidLine
        }

        let baseline = Ghostty.Config(settings: [:])
        let candidate = Ghostty.Config(settings: overrides)
        guard baseline.loaded, candidate.loaded else { throw SettingsError.unavailable }
        var existing = baseline.errors
        let errors = candidate.errors.filter { error in
            guard let index = existing.firstIndex(of: error) else { return true }
            existing.remove(at: index)
            return false
        }
        guard errors.isEmpty else { throw SettingsError.configuration(errors) }
        UserDefaults.standard.set(overrides, forKey: key)
    }

    private enum SettingsError: LocalizedError {
        case invalidLine
        case unavailable
        case configuration([String])

        var errorDescription: String? {
            switch self {
            case .invalidLine: "A configuration line contains an unsupported character or is too long."
            case .unavailable: "Ttyrex could not load the configuration."
            case .configuration(let errors): errors.joined(separator: "\n")
            }
        }
    }
}

enum TabBarPosition: String, CaseIterable, Identifiable {
    case top, left, right, bottom

    var id: Self { self }
    var isVertical: Bool { self == .left || self == .right }

    var label: String {
        switch self {
        case .top: "Above"
        case .left: "Left"
        case .right: "Right"
        case .bottom: "Below"
        }
    }
}

enum InterfaceMaterial: String, CaseIterable, Identifiable {
    case classic, glass
    var id: Self { self }
}

struct SettingsView: View {
    private enum Page: String, CaseIterable, Identifiable {
        case general = "General"
        case interface = "Interface"
        case themes = "Themes"
        case configuration = "Configuration"

        var id: Self { self }
        var icon: String {
            switch self {
            case .general: "gearshape"
            case .interface: "macwindow"
            case .themes: "paintpalette"
            case .configuration: "slider.horizontal.3"
            }
        }
    }

    unowned let appDelegate: AppDelegate
    @ObservedObject var ghostty: Ghostty.App
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("settings.appearance") private var appearance = ""
    @AppStorage("settings.material") private var material = InterfaceMaterial.classic
    @State private var page = Page.general
    @State private var options: [SettingsOption] = []
    @State private var saved = SettingsOverrides.saved
    @State private var draft = SettingsOverrides.saved
    @State private var error: String?
    @State private var pendingAppearance: AppDelegate.Appearance?

    private let tabBarKey = "macos-tab-bar-position"

    private var hasChanges: Bool { draft != saved || pendingAppearance != nil }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Page.allCases) { item in
                    Button {
                        page = item
                    } label: {
                        Label(item.rawValue, systemImage: item.icon)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .foregroundStyle(.primary)
                            .background(page == item ? SettingsChrome.selection : .clear,
                                        in: RoundedRectangle(cornerRadius: 8))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(page == item ? .isSelected : [])
                }
                Spacer()
            }
            .padding(12)
            .frame(width: 164)
            .frame(maxHeight: .infinity)
            .background(Color(nsColor: .windowBackgroundColor))

            Divider()

            VStack(spacing: 0) {
                Text(page.rawValue)
                    .font(.title2.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .accessibilityAddTraits(.isHeader)

                switch page {
                case .general:
                    general
                case .interface:
                    interface
                case .themes:
                    SettingsThemesView(theme: binding(for: "theme")) { selectedScheme in
                        pendingAppearance = if selectedScheme == colorScheme {
                            nil
                        } else {
                            selectedScheme == .light ? .light : .dark
                        }
                    } reloadConfiguration: {
                        ghostty.reloadConfig()
                    }
                case .configuration:
                    SettingsConfigurationView(options: options, draft: $draft)
                }

                if page != .general || hasChanges {
                    Divider()
                    actions
                }
            }
        }
        .frame(minWidth: 760, minHeight: 520)
        .tint(.primary)
        .onAppear { loadOptions(ghostty.config) }
        .onReceive(ghostty.$config) { loadOptions($0) }
    }

    private var actions: some View {
        HStack {
            if let error {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .textSelection(.enabled)
                    .lineLimit(4)
                    .help(error)
            } else if let pendingAppearance {
                Text(pendingAppearance == .dark ? "Apply switches to Dark." : "Apply switches to Light.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Revert") {
                draft = saved
                pendingAppearance = nil
                error = nil
            }
            .buttonStyle(.bordered)
            .disabled(!hasChanges)
            Button("Apply") { apply() }
                .buttonStyle(.bordered)
                .fontWeight(.semibold)
                .disabled(!hasChanges)
        }
        .padding(12)
    }

    private var general: some View {
        VStack(alignment: .leading) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 48, height: 48)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Ttyrex").font(.headline)
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown version")
                        .font(.callout.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                Spacer()
                SettingsUpdateButton(appDelegate: appDelegate, model: appDelegate.updateViewModel)
            }
            .padding(16)
            .background(SettingsChrome.panel, in: RoundedRectangle(cornerRadius: 14))
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private var interface: some View {
        SettingsInterfaceView(
            appearance: $appearance,
            material: $material,
            position: binding(for: tabBarKey)
        )
        .onChange(of: appearance) { _ in
            pendingAppearance = nil
            appDelegate.setAppearance(nil)
        }
    }

    private func binding(for key: String) -> Binding<String> {
        Binding {
            if let value = draft[key], !value.isEmpty { return value }
            if key == tabBarKey, draft[key] == "" { return TabBarPosition.top.rawValue }
            return options.first(where: { $0.key == key })?.value ?? ""
        } set: {
            draft[key] = $0
        }
    }

    private func loadOptions(_ config: Ghostty.Config) {
        guard let pointer = config.config else { return }
        let data = Ghostty.AllocatedString(ghostty_config_settings(pointer)).string
        if let decoded = try? JSONDecoder().decode([SettingsOption].self, from: Data(data.utf8)) {
            options = decoded.filter(\.isAvailableOnMacOS).sorted { $0.key < $1.key }
        }
    }

    private func apply() {
        do {
            let configurationChanged = draft != saved
            if configurationChanged {
                try SettingsOverrides.save(draft)
                saved = draft
            }
            if let pendingAppearance {
                appearance = pendingAppearance.rawValue
                self.pendingAppearance = nil
                appDelegate.setAppearance(nil)
            }
            if configurationChanged {
                ghostty.reloadConfig()
            }
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

private struct SettingsUpdateButton: View {
    unowned let appDelegate: AppDelegate
    @ObservedObject var model: UpdateViewModel
    @State private var waitingForUpdate = false
    @State private var showingUpdate = false

    var body: some View {
        Button("Check Now") {
            waitingForUpdate = appDelegate.updateController.hasUnobtrusiveTarget
            appDelegate.checkForUpdates(nil)
        }
        .buttonStyle(.bordered)
        .disabled(!appDelegate.supportsUpdateChecks)
        .help(appDelegate.supportsUpdateChecks ? "Check for a new version of Ttyrex." : "This build has no update feed.")
        .popover(isPresented: $showingUpdate, arrowEdge: .bottom) {
            UpdatePopoverView(model: model)
                .tint(SettingsChrome.controlTint)
        }
        .onChange(of: model.state) { state in
            if state.isHidden {
                showingUpdate = false
            } else if waitingForUpdate {
                waitingForUpdate = false
                if case .installing = state { return }
                showingUpdate = true
            }
        }
    }
}
