import SwiftUI

enum SettingsChrome {
    static let panel = Color.primary.opacity(0.045)
    static let selection = Color.primary.opacity(0.12)
    static let border = Color.primary.opacity(0.13)
    static let controlTint = Color(white: 0.48)
}

struct SettingsInterfaceView: View {
    private enum Scheme: String, CaseIterable, Identifiable {
        case configured = ""
        case auto = "system"
        case light
        case dark

        var id: Self { self }
        var title: String {
            switch self {
            case .configured: "Configured"
            case .auto: "Auto"
            case .light: "Light"
            case .dark: "Dark"
            }
        }
    }

    @Environment(\.colorScheme) private var colorScheme
    @Binding var appearance: String
    @Binding var material: InterfaceMaterial
    @Binding var position: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 9) {
                    sectionTitle("Appearance")
                    Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 9) {
                        GridRow {
                            groupTitle("Color scheme").gridCellColumns(4)
                            groupTitle("Interface style").gridCellColumns(2)
                        }
                        GridRow {
                            ForEach(Scheme.allCases) { scheme in
                                option(scheme.title, isSelected: appearance == scheme.rawValue) {
                                    appearance = scheme.rawValue
                                } preview: {
                                    schemePreview(scheme)
                                }
                            }
                            ForEach(InterfaceMaterial.allCases) { style in
                                option(style.rawValue.capitalized, isSelected: material == style) {
                                    material = style
                                } preview: {
                                    materialPreview(style)
                                }
                            }
                        }
                    }
                    .padding(12)
                    .background(SettingsChrome.panel, in: RoundedRectangle(cornerRadius: 14))
                }

                VStack(alignment: .leading, spacing: 9) {
                    sectionTitle("Toolbar")
                    HStack(spacing: 10) {
                        ForEach(TabBarPosition.allCases) { edge in
                            option(edge.label, isSelected: position == edge.rawValue) {
                                position = edge.rawValue
                            } preview: {
                                ToolbarPositionIcon(position: edge)
                                    .padding(.vertical, 4)
                            }
                        }
                    }
                    .padding(12)
                    .background(SettingsChrome.panel, in: RoundedRectangle(cornerRadius: 14))
                    Text("Applies to the compact tab strip.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    private func groupTitle(_ title: String) -> some View {
        Text(title)
            .font(.callout.weight(.medium))
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func option<Preview: View>(
        _ title: String,
        isSelected: Bool,
        action: @escaping () -> Void,
        @ViewBuilder preview: () -> Preview
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                preview()
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.caption.weight(isSelected ? .semibold : .regular))
                    .lineLimit(1)
            }
            .padding(5)
            .padding(.bottom, 2)
            .frame(maxWidth: .infinity)
            .foregroundStyle(.primary)
            .background(isSelected ? SettingsChrome.selection : .clear,
                        in: RoundedRectangle(cornerRadius: 9))
            .overlay {
                RoundedRectangle(cornerRadius: 9)
                    .strokeBorder(isSelected ? Color.primary.opacity(0.65) : SettingsChrome.border,
                                  lineWidth: isSelected ? 1.5 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func schemePreview(_ scheme: Scheme) -> some View {
        Group {
            switch scheme {
            case .configured:
                previewScene([Color(red: 0.37, green: 0.17, blue: 0.64), .pink],
                             symbol: "slider.horizontal.3") {
                    SettingsTerminalIcon(isDark: colorScheme == .dark, accent: .purple)
                }
            case .auto:
                previewScene([Color(red: 0.33, green: 0.24, blue: 0.69), .orange],
                             symbol: "circle.lefthalf.filled") {
                    ZStack {
                        SettingsTerminalIcon(isDark: false, accent: .orange)
                            .offset(x: -9, y: -4)
                        SettingsTerminalIcon(isDark: true, accent: .mint)
                            .offset(x: 9, y: 4)
                    }
                }
            case .light:
                previewScene([Color(red: 0.88, green: 0.36, blue: 0.25), .yellow], symbol: "sun.max.fill") {
                    SettingsTerminalIcon(isDark: false, accent: .orange)
                }
            case .dark:
                previewScene([Color(red: 0.13, green: 0.16, blue: 0.37), .indigo], symbol: "moon.stars.fill") {
                    SettingsTerminalIcon(isDark: true, accent: .mint)
                }
            }
        }
    }

    private func materialPreview(_ style: InterfaceMaterial) -> some View {
        Group {
            switch style {
            case .classic:
                previewScene([Color(red: 0.53, green: 0.17, blue: 0.30), .orange], symbol: "square.stack.fill") {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(red: 0.41, green: 0.13, blue: 0.22))
                        .frame(width: 33, height: 26)
                        .offset(x: -4, y: 4)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(.linearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom))
                        .overlay {
                            Image(systemName: "command")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color(red: 0.35, green: 0.13, blue: 0.10))
                        }
                        .frame(width: 33, height: 26)
                        .offset(x: 1, y: -1)
                }
            case .glass:
                previewScene([Color(red: 0.04, green: 0.35, blue: 0.43), .mint], symbol: "sparkles") {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(.pink.opacity(0.85))
                        .frame(width: 26, height: 25)
                        .rotationEffect(.degrees(26))
                        .offset(x: -7, y: 1)
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.linearGradient(colors: [.white.opacity(0.58), .cyan.opacity(0.2)],
                                                      startPoint: .topLeading, endPoint: .bottomTrailing))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.78))
                                }
                        }
                        .frame(width: 36, height: 25)
                        .offset(x: 4, y: -2)
                }
            }
        }
    }

    private func previewScene<Artwork: View>(
        _ colors: [Color],
        symbol: String,
        @ViewBuilder artwork: () -> Artwork
    ) -> some View {
        ZStack {
            Rectangle()
                .fill(.linearGradient(colors: colors, startPoint: .bottomLeading, endPoint: .topTrailing))
            ZStack(alignment: .topTrailing) {
                Circle()
                    .fill(.white.opacity(0.14))
                    .frame(width: 68, height: 68)
                    .offset(x: 14, y: -30)
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.86))
                    .padding(5)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            ZStack {
                artwork()
            }
            .offset(x: -7, y: 2)
        }
        .frame(height: 57)
        .clipShape(.rect(cornerRadius: 6))
    }
}

private struct SettingsTerminalIcon: View {
    let isDark: Bool
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 2) {
                ForEach([Color.pink, .yellow, .mint], id: \.self) { color in
                    Circle().fill(color).frame(width: 3, height: 3)
                }
                Spacer(minLength: 0)
            }
            .padding(4)
            .background(isDark ? Color(red: 0.19, green: 0.20, blue: 0.32) : Color(white: 0.91))

            HStack(spacing: 3) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 7, weight: .bold))
                    .foregroundStyle(isDark ? Color.white : Color(red: 0.23, green: 0.17, blue: 0.31))
                RoundedRectangle(cornerRadius: 1)
                    .fill(accent)
                    .frame(width: 6, height: 3)
            }
            .padding(.leading, 5)
            Spacer(minLength: 0)
        }
        .frame(width: 43, height: 27)
        .background(isDark ? Color(red: 0.09, green: 0.10, blue: 0.19) : Color(white: 0.99))
        .clipShape(.rect(cornerRadius: 4))
        .shadow(color: .black.opacity(0.32), radius: 2, y: 2)
    }
}

private struct ToolbarPositionIcon: View {
    let position: TabBarPosition

    private var accent: Color {
        switch position {
        case .top: Color(red: 1.0, green: 0.68, blue: 0.35)
        case .left: Color(red: 0.41, green: 0.85, blue: 0.72)
        case .right: Color(red: 0.79, green: 0.59, blue: 0.98)
        case .bottom: Color(red: 1.0, green: 0.52, blue: 0.64)
        }
    }

    private var alignment: Alignment {
        switch position {
        case .top: .top
        case .left: .leading
        case .right: .trailing
        case .bottom: .bottom
        }
    }

    var body: some View {
        ZStack(alignment: alignment) {
            RoundedRectangle(cornerRadius: 5)
                .fill(Color(red: 0.16, green: 0.18, blue: 0.27))
            RoundedRectangle(cornerRadius: 2)
                .fill(accent)
                .frame(width: position.isVertical ? 8 : nil, height: position.isVertical ? nil : 7)
                .padding(3)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 5)
                .strokeBorder(accent.opacity(0.80))
        }
        .frame(width: 46, height: 29)
        .environment(\.layoutDirection, .leftToRight)
    }
}
