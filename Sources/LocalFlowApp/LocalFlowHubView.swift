import SwiftUI

struct LocalFlowHubView: View {
    @ObservedObject var model: LocalFlowHubModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            HStack(spacing: 0) {
                HubSidebar(model: model)
                    .frame(width: 212)

                ZStack {
                    HubPalette.canvas
                        .ignoresSafeArea()

                    VStack(spacing: 0) {
                        if model.updatePresentation != .hidden {
                            HubUpdateBanner(model: model)
                                .padding(.horizontal, 30)
                                .padding(.top, 18)
                                .transition(
                                    reduceMotion
                                        ? .opacity
                                        : .move(edge: .top).combined(with: .opacity)
                                )
                        }

                        selectedPage
                            .id(model.selectedSection)
                            .transition(
                                reduceMotion
                                    ? .identity
                                    : .asymmetric(
                                        insertion: .opacity.combined(with: .move(edge: .trailing)),
                                        removal: .opacity
                                    )
                            )
                    }
                }
            }

            if !model.statusMessage.isEmpty {
                HubToast(
                    message: model.statusMessage,
                    isError: model.statusIsError
                )
                .padding(24)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(minWidth: 940, minHeight: 640)
        .background(HubPalette.canvas)
        .environment(\.colorScheme, .dark)
        .animation(
            reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.86),
            value: model.selectedSection
        )
        .animation(.easeOut(duration: 0.2), value: model.statusMessage)
        .animation(
            reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.88),
            value: model.updatePresentation
        )
    }

    @ViewBuilder
    private var selectedPage: some View {
        switch model.selectedSection {
        case .home:
            LocalFlowHomeView(model: model)
        case .history:
            LocalFlowHistoryView(model: model)
        case .insights:
            LocalFlowInsightsView(model: model)
        case .dictionary:
            LocalFlowDictionaryView(model: model)
        case .interface:
            LocalFlowInterfaceView(model: model)
        case .settings:
            LocalFlowSettingsView(model: model)
        case .diagnostics:
            LocalFlowDiagnosticsView(model: model)
        }
    }
}

private struct HubUpdateBanner: View {
    @ObservedObject var model: LocalFlowHubModel

    private var update: LocalFlowAvailableUpdate? {
        model.updatePresentation.update
    }

    private var isInstalling: Bool {
        if case .installing = model.updatePresentation {
            return true
        }
        return false
    }

    private var failureMessage: String? {
        if case let .failed(_, message) = model.updatePresentation {
            return message
        }
        return nil
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                HubPalette.purple.opacity(0.2),
                                HubPalette.blue.opacity(0.12)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(
                    systemName: failureMessage == nil
                        ? "arrow.down.circle.fill"
                        : "exclamationmark.triangle.fill"
                )
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(
                    failureMessage == nil ? HubPalette.purple : Color.orange
                )
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(
                    isInstalling
                        ? "Mise à jour en cours…"
                        : failureMessage == nil
                            ? "Une mise à jour est disponible"
                            : "La mise à jour doit être relancée"
                )
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)

                Text(
                    failureMessage
                        ?? (isInstalling
                            ? "LocalFlow va se relancer automatiquement."
                            : "Appuyez sur « Mise à jour » pour appliquer les dernières améliorations.")
                )
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(2)
            }

            Spacer(minLength: 14)

            if let update {
                Text(update.shortCommit)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 9)
                    .frame(height: 25)
                    .background(HubPalette.softFill)
                    .clipShape(Capsule())
                    .accessibilityLabel("Version \(update.shortCommit)")
            }

            if isInstalling {
                ProgressView()
                    .controlSize(.small)
                    .frame(width: 36, height: 36)
                    .accessibilityLabel("Mise à jour en cours")
            } else {
                Button {
                    model.installAvailableUpdate()
                } label: {
                    Label(
                        failureMessage == nil ? "Mise à jour" : "Réessayer",
                        systemImage: "arrow.down"
                    )
                }
                .buttonStyle(HubPrimaryButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 66)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(HubPalette.card)
                .shadow(color: .black.opacity(0.07), radius: 16, y: 6)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            HubPalette.purple.opacity(0.38),
                            HubPalette.blue.opacity(0.14)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    lineWidth: 1
                )
        }
        .accessibilityElement(children: .contain)
    }
}

private struct HubSidebar: View {
    @ObservedObject var model: LocalFlowHubModel

    private let primarySections: [LocalFlowHubSection] = [
        .home, .history, .insights, .dictionary, .interface
    ]

    private func badge(for section: LocalFlowHubSection) -> HubSidebarBadge? {
        switch section {
        case .history:
            return model.historyRecords.isEmpty ? nil : .count(model.historyRecords.count)
        case .dictionary:
            let count = model.dictionarySuggestions.count
            return count == 0 ? nil : .label("\(count) new")
        case .diagnostics:
            return model.diagnosticIssueCount == 0 ? nil : .warning
        default:
            return nil
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            brand
                .padding(.top, 34)
                .padding(.horizontal, 20)

            Button {
                model.selectedSection = .history
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11, weight: .medium))
                    Text("Search transcripts")
                        .font(.system(size: 12))
                    Spacer()
                }
                .foregroundStyle(.white.opacity(0.5))
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(.white.opacity(0.04))
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(.white.opacity(0.06), lineWidth: 0.75)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 14)
            .padding(.top, 22)

            Text("Workspace")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.42))
                .padding(.top, 20)
                .padding(.bottom, 8)
                .padding(.horizontal, 22)

            VStack(spacing: 3) {
                ForEach(primarySections) { section in
                    HubSidebarButton(
                        section: section,
                        isSelected: model.selectedSection == section,
                        badge: badge(for: section)
                    ) {
                        model.selectedSection = section
                    }
                }
            }
            .padding(.horizontal, 12)

            Spacer(minLength: 24)

            shortcutCard
                .padding(.horizontal, 14)
                .padding(.bottom, 18)

            VStack(spacing: 5) {
                HubSidebarButton(
                    section: .settings,
                    isSelected: model.selectedSection == .settings
                ) {
                    model.selectedSection = .settings
                }

                HubSidebarButton(
                    section: .diagnostics,
                    isSelected: model.selectedSection == .diagnostics,
                    badge: badge(for: .diagnostics)
                ) {
                    model.selectedSection = .diagnostics
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 20)
        }
        .background(HubPalette.sidebar)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(.white.opacity(0.06))
                .frame(width: 1)
        }
    }

    private var brand: some View {
        HStack(spacing: 12) {
            GlassOrbView(
                theme: OrbEvolution.progression(
                    forWords: model.insights.totalWords,
                    overrideID: model.configuration.orbThemeOverride
                ).theme,
                diameter: 42,
                isAnimating: model.isHubAnimationActive
            )

            VStack(alignment: .leading, spacing: 1) {
                Text("LocalFlow")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Private dictation")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("LocalFlow, private dictation")
    }

    private var shortcutCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Circle()
                    .fill(HubPalette.healthy)
                    .frame(width: 7, height: 7)
                    .shadow(color: HubPalette.healthy.opacity(0.7), radius: 5)
                Text("Ready to listen")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                Text(model.configuration.outputMode.compactDisplayName)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
            }

            HStack(spacing: 6) {
                HubKeycap("fn")
                Text("hold to talk")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.42))
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white.opacity(0.035))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(.white.opacity(0.07), lineWidth: 0.75)
        }
    }
}

enum HubSidebarBadge {
    case count(Int)
    case label(String)
    case warning
}

private struct HubSidebarButton: View {
    let section: LocalFlowHubSection
    let isSelected: Bool
    var badge: HubSidebarBadge? = nil
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: section.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 22)
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.5))

                Text(section.title)
                    .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.66))

                Spacer()

                switch badge {
                case let .some(.count(value)):
                    Text("\(value)")
                        .font(.system(size: 10, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.4))
                case let .some(.label(text)):
                    Text(text)
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 7)
                        .frame(height: 18)
                        .background(Capsule().fill(.white.opacity(0.09)))
                case .some(.warning):
                    Circle()
                        .fill(HubPalette.warning)
                        .frame(width: 7, height: 7)
                case .none:
                    EmptyView()
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color(white: 0.115))
                        .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                        .overlay {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(.white.opacity(0.07), lineWidth: 0.75)
                        }
                } else {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.white.opacity(isHovering ? 0.045 : 0))
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}

struct HubPageHeader<Trailing: View>: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    @ViewBuilder let trailing: () -> Trailing

    init(
        eyebrow: String,
        title: String,
        subtitle: String,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing
    }

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(alignment: .leading, spacing: 5) {
                if !eyebrow.isEmpty {
                    Text(eyebrow.uppercased())
                        .font(.system(size: 9, weight: .semibold))
                        .tracking(1.15)
                        .foregroundStyle(.secondary)
                }

                Text(title)
                    .font(.system(size: 26, weight: .medium))
                    .tracking(-0.6)
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(.secondary)
            }

            Spacer()
            trailing()
        }
    }
}

extension HubPageHeader where Trailing == EmptyView {
    init(eyebrow: String, title: String, subtitle: String) {
        self.init(eyebrow: eyebrow, title: title, subtitle: subtitle) {
            EmptyView()
        }
    }
}

struct HubCard<Content: View>: View {
    var padding: CGFloat = 20
    @ViewBuilder let content: () -> Content
    @State private var hoverLocation: CGPoint?

    var body: some View {
        content()
            .padding(padding)
            .background {
                GeometryReader { proxy in
                    ZStack {
                        RoundedRectangle(
                            cornerRadius: HubRadius.card,
                            style: .continuous
                        )
                        .fill(
                            LinearGradient(
                                colors: [HubPalette.cardTop, HubPalette.cardBottom],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                        if let hoverLocation {
                            RadialGradient(
                                colors: [
                                    Color.primary.opacity(0.045),
                                    Color.primary.opacity(0)
                                ],
                                center: UnitPoint(
                                    x: max(
                                        0,
                                        min(1, hoverLocation.x / proxy.size.width)
                                    ),
                                    y: max(
                                        0,
                                        min(1, hoverLocation.y / proxy.size.height)
                                    )
                                ),
                                startRadius: 0,
                                endRadius: 150
                            )
                        }
                    }
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: HubRadius.card,
                            style: .continuous
                        )
                    )
                    .shadow(color: .black.opacity(0.45), radius: 22, y: 14)
                }
            }
            .overlay {
                RoundedRectangle(
                    cornerRadius: HubRadius.card,
                    style: .continuous
                )
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            .white.opacity(hoverLocation == nil ? 0.1 : 0.15),
                            .white.opacity(hoverLocation == nil ? 0.045 : 0.08)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.75
                )
            }
            .contentShape(
                RoundedRectangle(
                    cornerRadius: HubRadius.card,
                    style: .continuous
                )
            )
            .onContinuousHover { phase in
                switch phase {
                case let .active(location):
                    hoverLocation = location
                case .ended:
                    hoverLocation = nil
                }
            }
    }
}

struct HubKeycap: View {
    let label: String

    init(_ label: String) {
        self.label = label
    }

    var body: some View {
        Text(label)
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .foregroundStyle(.white.opacity(0.9))
            .padding(.horizontal, 8)
            .frame(height: 23)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.17), Color(white: 0.12)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: .black.opacity(0.6), radius: 0, y: 1)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(.white.opacity(0.09), lineWidth: 0.75)
            }
    }
}

struct HubPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color(white: 0.06))
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color(white: configuration.isPressed ? 0.8 : 0.93))
            )
            .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
    }
}

struct HubSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(Color(white: configuration.isPressed ? 0.09 : 0.115))
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(HubPalette.border, lineWidth: 1)
            }
    }
}

private struct HubToast: View {
    let message: String
    let isError: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .foregroundStyle(isError ? .orange : .green)
            Text(message)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(.regularMaterial, in: Capsule())
        .overlay {
            Capsule()
                .stroke(.white.opacity(0.18), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.16), radius: 20, y: 8)
    }
}

enum HubPalette {
    static let purple = Color(red: 0.65, green: 0.29, blue: 1)
    static let blue = Color(red: 0.18, green: 0.61, blue: 1)
    static let cyan = Color(red: 0.33, green: 0.88, blue: 1)
    static let canvas = Color(red: 0.055, green: 0.055, blue: 0.063)
    static let sidebar = Color(red: 0.039, green: 0.039, blue: 0.043)
    static let card = Color(red: 0.08, green: 0.08, blue: 0.09)
    static let cardTop = Color(red: 0.094, green: 0.094, blue: 0.106)
    static let cardBottom = Color(red: 0.075, green: 0.075, blue: 0.082)
    static let softFill = Color.white.opacity(0.06)
    static let border = Color.white.opacity(0.07)
    static let healthy = Color(red: 0.49, green: 0.89, blue: 0.69)
    static let warning = Color(red: 0.96, green: 0.78, blue: 0.49)
}

enum HubRadius {
    static let card: CGFloat = 18
    static let hero: CGFloat = 22
    static let control: CGFloat = 10
    static let compact: CGFloat = 8
}
