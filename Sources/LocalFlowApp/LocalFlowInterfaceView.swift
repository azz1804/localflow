import LocalFlowCore
import SwiftUI

/// Shows how the recording bar looks in each state and lets the user choose
/// between the expanded bar and the compact bubble.
struct LocalFlowInterfaceView: View {
    @ObservedObject var model: LocalFlowHubModel
    @State private var previewState: PreviewState = .listening

    enum PreviewState: String, CaseIterable, Identifiable {
        case idle = "Idle"
        case listening = "Listening"
        case handsFree = "Hands-free"
        case writing = "Writing"
        case pasted = "Pasted"
        case attention = "Needs attention"

        var id: String { rawValue }

        var detail: String {
            switch self {
            case .idle:
                return "Waits for fn"
            case .listening:
                return "Hold fn · live voice level"
            case .handsFree:
                return "fn space or clap twice"
            case .writing:
                return "The model is writing"
            case .pasted:
                return "Text landed in your app"
            case .attention:
                return "Saved locally, will retry"
            }
        }

        var dot: Color {
            switch self {
            case .idle:
                return Color.white.opacity(0.4)
            case .listening:
                return Color(red: 0.65, green: 0.29, blue: 1)
            case .handsFree:
                return Color(red: 0.94, green: 0.3, blue: 0.77)
            case .writing:
                return Color(red: 0.18, green: 0.61, blue: 1)
            case .pasted:
                return HubPalette.healthy
            case .attention:
                return HubPalette.warning
            }
        }
    }

    private var theme: OrbTheme {
        let base = OrbEvolution.progression(
            forWords: model.insights.totalWords,
            overrideID: model.configuration.orbThemeOverride
        ).theme
        guard previewState == .attention else {
            return base
        }
        return OrbEvolution.themes.first { $0.material == .lava } ?? base
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HubPageHeader(
                    eyebrow: "Recording bar",
                    title: "Interface",
                    subtitle: "How LocalFlow shows up while you talk: small, calm, out of the way"
                )

                stage

                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6),
                    spacing: 8
                ) {
                    ForEach(PreviewState.allCases) { state in
                        stateButton(state)
                    }
                }

                HStack(alignment: .top, spacing: 14) {
                    HubCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HubCardTitle(symbol: "rectangle.on.rectangle", title: "Bar style")
                            HStack(spacing: 10) {
                                styleCard(
                                    compact: false,
                                    title: "Flow bar",
                                    detail: "Orb, voice level, timer and mode. Turns vertical when you drag it to a screen edge."
                                )
                                styleCard(
                                    compact: true,
                                    title: "Bubble",
                                    detail: "Just your orb. The smallest way to see LocalFlow listen."
                                )
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)

                    HubCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HubCardTitle(symbol: "hand.tap", title: "While you talk")
                            tip(keys: ["fn"], text: "Hold to talk, release to paste")
                            tip(keys: ["fn", "space"], text: "Hands-free, press again to stop")
                            tip(keys: ["esc"], text: "Cancel without pasting")
                            tip(keys: ["2×"], text: "Double-click the bar to switch to the bubble")
                        }
                    }
                    .frame(width: 320)
                }
            }
            .padding(.horizontal, 30)
            .padding(.top, 28)
            .padding(.bottom, 36)
        }
    }

    // MARK: Stage

    private var stage: some View {
        ZStack {
            RoundedRectangle(cornerRadius: HubRadius.card, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [Color(red: 0.11, green: 0.1, blue: 0.2), Color(white: 0.05)],
                        center: UnitPoint(x: 0.2, y: 0),
                        startRadius: 0,
                        endRadius: 700
                    )
                )

            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle().fill(Color.white.opacity(0.16)).frame(width: 9, height: 9)
                    }
                    Text("Cursor — HotkeyController.swift")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.4))
                        .padding(.leading, 8)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .frame(height: 30)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Color.white.opacity(0.05)).frame(height: 1)
                }

                VStack(alignment: .leading, spacing: 9) {
                    placeholderLine(0.46)
                    placeholderLine(0.68)
                    placeholderLine(0.38)
                    if previewState == .pasted {
                        Text("Dans HotkeyController, le raccourci de secours ne répond plus…")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(.top, 4)
                    }
                    Spacer()
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(white: 0.085))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 0.75)
            }
            .padding(.horizontal, 70)
            .padding(.top, 36)
            .padding(.bottom, 70)

            VStack {
                Spacer()
                if model.recordingBarIsCompact {
                    bubble
                } else {
                    pill
                }
            }
            .padding(.bottom, 18)
        }
        .frame(height: 320)
        .overlay {
            RoundedRectangle(cornerRadius: HubRadius.card, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75)
        }
        .clipShape(RoundedRectangle(cornerRadius: HubRadius.card, style: .continuous))
    }

    private func placeholderLine(_ width: CGFloat) -> some View {
        GeometryReader { proxy in
            Capsule()
                .fill(Color.white.opacity(0.07))
                .frame(width: proxy.size.width * width, height: 7)
        }
        .frame(height: 7)
    }

    private var pill: some View {
        HStack(spacing: 12) {
            GlassOrbView(
                theme: theme,
                diameter: previewState == .idle ? 26 : 34,
                isAnimating: model.isHubAnimationActive
            )

            if previewState == .listening || previewState == .handsFree {
                HubVoiceLevel(
                    color: previewState == .handsFree ? PreviewState.handsFree.dot : .white,
                    isAnimating: model.isHubAnimationActive
                )
                Text(previewState == .handsFree ? "0:42" : "0:07")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.8))
            }

            Text(pillLabel)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(pillLabelColor)
                .lineLimit(1)

            if previewState == .listening || previewState == .handsFree || previewState == .writing {
                Text(model.configuration.outputMode.compactDisplayName)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(HubModeTint.color(for: model.configuration.outputMode))
                    .padding(.horizontal, 8)
                    .frame(height: 20)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
            }
        }
        .padding(.leading, 6)
        .padding(.trailing, 16)
        .frame(height: previewState == .idle ? 36 : 46)
        .background(Capsule().fill(Color.black.opacity(0.9)))
        .overlay {
            Capsule().stroke(
                previewState == .attention ? HubPalette.warning.opacity(0.45) : Color.white.opacity(0.1),
                lineWidth: 0.75
            )
        }
        .shadow(color: theme.secondary.color.opacity(0.35), radius: 22)
        .animation(.easeOut(duration: 0.2), value: previewState)
    }

    private var bubble: some View {
        GlassOrbView(theme: theme, diameter: 54, isAnimating: model.isHubAnimationActive)
            .padding(5)
            .background(Circle().fill(Color.black.opacity(0.85)))
            .overlay { Circle().stroke(Color.white.opacity(0.1), lineWidth: 0.75) }
            .shadow(color: theme.secondary.color.opacity(0.4), radius: 22)
    }

    private var pillLabel: String {
        switch previewState {
        case .idle:
            return "fn to talk"
        case .listening:
            return "Listening"
        case .handsFree:
            return "esc to stop"
        case .writing:
            return "Writing your \(model.configuration.outputMode == .email ? "email" : "prompt")…"
        case .pasted:
            return "Pasted in Cursor · 46 words"
        case .attention:
            return "Offline — saved, retrying"
        }
    }

    private var pillLabelColor: Color {
        switch previewState {
        case .pasted:
            return HubPalette.healthy
        case .attention:
            return HubPalette.warning
        default:
            return .white
        }
    }

    // MARK: Controls

    private func stateButton(_ state: PreviewState) -> some View {
        let isSelected = state == previewState
        return Button {
            previewState = state
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 7) {
                    Circle().fill(state.dot).frame(width: 7, height: 7)
                    Text(state.rawValue)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                }
                Text(state.detail)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(11)
            .frame(maxWidth: .infinity, minHeight: 62, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Color.white.opacity(0.08) : HubPalette.cardBottom)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.25) : HubPalette.border, lineWidth: isSelected ? 1 : 0.75)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func styleCard(compact: Bool, title: String, detail: String) -> some View {
        let isSelected = model.recordingBarIsCompact == compact
        return Button {
            model.setRecordingBarCompact(compact)
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.black.opacity(0.35))
                    if compact {
                        Circle()
                            .fill(theme.secondary.color)
                            .frame(width: 18, height: 18)
                            .shadow(color: theme.secondary.color.opacity(0.8), radius: 6)
                    } else {
                        Capsule()
                            .fill(Color.white.opacity(0.18))
                            .frame(width: 84, height: 16)
                            .overlay(alignment: .leading) {
                                Circle()
                                    .fill(theme.secondary.color)
                                    .frame(width: 12, height: 12)
                                    .padding(.leading, 2)
                            }
                    }
                }
                .frame(height: 64)

                HStack {
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 12))
                        .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.3))
                }
                Text(detail)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Color.white.opacity(0.06) : Color.clear)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.25) : HubPalette.border, lineWidth: isSelected ? 1 : 0.75)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func tip(keys: [String], text: String) -> some View {
        HStack(spacing: 6) {
            ForEach(keys, id: \.self) { key in
                HubKeycap(key)
            }
            Text(text)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .padding(.leading, 4)
            Spacer()
        }
    }
}

/// Fourteen bars that move like a live voice level.
struct HubVoiceLevel: View {
    var color: Color
    var isAnimating: Bool

    private static let seeds: [Double] = [0.5, 0.8, 0.4, 1, 0.7, 0.9, 0.35, 0.85, 0.6, 1, 0.45, 0.75, 0.55, 0.3]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: !isAnimating || reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: 3) {
                ForEach(Array(Self.seeds.enumerated()), id: \.offset) { index, seed in
                    let wave = 0.55 + 0.45 * sin(time * 6 + Double(index) * 0.9)
                    Capsule()
                        .fill(color.opacity(0.9))
                        .frame(width: 2.5, height: CGFloat(4 + 16 * seed * wave))
                }
            }
            .frame(height: 22)
        }
    }
}
