import Charts
import LocalFlowCore
import SwiftUI

struct LocalFlowHomeView: View {
    @ObservedObject var model: LocalFlowHubModel

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    private var progression: OrbProgression {
        OrbEvolution.progression(
            forWords: model.insights.totalWords,
            overrideID: model.configuration.orbThemeOverride
        )
    }

    private var todayStat: DictationDayStat? {
        model.insights.dailyStats.last {
            Calendar.current.isDateInToday($0.date)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HubPageHeader(
                    eyebrow: Date().formatted(.dateTime.weekday(.wide).day().month(.wide)),
                    title: greeting,
                    subtitle: homeSubtitle
                ) {
                    Button {
                        model.refresh()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .frame(width: 16, height: 16)
                    }
                    .buttonStyle(HubSecondaryButtonStyle())
                    .help("Refresh")
                }

                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 14) {
                        hero
                            .frame(maxWidth: .infinity)
                        VStack(spacing: 14) {
                            todayCard
                            nextOrbCard
                        }
                        .frame(width: 250)
                    }

                    VStack(spacing: 14) {
                        hero
                        HStack(alignment: .top, spacing: 14) {
                            todayCard
                            nextOrbCard
                        }
                    }
                }

                LazyVGrid(columns: columns, spacing: 14) {
                    HubMetricCard(
                        title: "Words produced",
                        value: HubFormat.compact(model.insights.totalWords),
                        caption: HubFormat.trackingSince(model.insights.firstDictationAt),
                        symbol: "text.alignleft",
                        tint: .primary.opacity(0.68)
                    )
                    HubMetricCard(
                        title: "Dictation speed",
                        value: "\(Int(model.insights.averageWordsPerMinute.rounded())) wpm",
                        caption: "words per minute",
                        symbol: "gauge.with.dots.needle.67percent",
                        tint: .primary.opacity(0.68)
                    )
                    HubMetricCard(
                        title: "Time saved",
                        value: HubFormat.duration(model.insights.estimatedTimeSavedSeconds),
                        caption: "vs. typing at 40 wpm",
                        symbol: "hourglass",
                        tint: .primary.opacity(0.68)
                    )
                    HubMetricCard(
                        title: "Current streak",
                        value: "\(model.insights.currentStreakDays) \(model.insights.currentStreakDays == 1 ? "day" : "days")",
                        caption: "in a row",
                        symbol: "flame",
                        tint: .primary.opacity(0.68)
                    )
                }

                HStack(alignment: .top, spacing: 14) {
                    weeklyActivity
                        .frame(maxWidth: .infinity)

                    recentActivity
                        .frame(width: 330)
                }
            }
            .padding(.horizontal, 30)
            .padding(.top, 28)
            .padding(.bottom, 36)
        }
    }

    private var hero: some View {
        HubRecordingHero(
            progression: progression,
            isAnimationActive: model.isHubAnimationActive,
            outputMode: model.configuration.outputMode,
            onSelectOutputMode: model.selectOutputMode
        )
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12:
            return "Good morning"
        case 12..<18:
            return "Good afternoon"
        default:
            return "Good evening"
        }
    }

    private var homeSubtitle: String {
        guard let last = model.historyRecords.first else {
            return "Your private voice workspace is ready."
        }
        return "Last dictation in \(last.targetApplication?.displayName ?? "an app") · \(HubFormat.relative(last.createdAt))"
    }

    private var todayCard: some View {
        HubCard(padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HubCardTitle(symbol: "clock", title: "Today")

                HStack(alignment: .top, spacing: 0) {
                    todayValue(
                        "\(todayStat?.words ?? 0)",
                        label: "words"
                    )
                    Divider().frame(height: 34).padding(.horizontal, 10)
                    todayValue(
                        "\(todayStat?.dictations ?? 0)",
                        label: "dictations"
                    )
                    Divider().frame(height: 34).padding(.horizontal, 10)
                    todayValue(
                        HubFormat.duration(todayStat?.durationSeconds ?? 0),
                        label: "voice time"
                    )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func todayValue(_ value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.system(size: 20, weight: .regular))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var nextOrbCard: some View {
        let current = progression
        HubCard(padding: 18) {
            if let next = current.nextTheme {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        GlassOrbView(
                            theme: next,
                            diameter: 60,
                            isAnimating: model.isHubAnimationActive
                        )
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Next orb")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.secondary)
                            Text(next.name)
                                .font(.system(size: 14, weight: .semibold))
                            Text(next.material.tagline)
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(.white.opacity(0.07))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                current.theme.secondary.color,
                                                next.secondary.color
                                            ],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(4, proxy.size.width * current.progressToNext))
                            }
                        }
                        .frame(height: 4)

                        HStack {
                            Text("\(HubFormat.compact(current.remainingWords)) words to go")
                            Spacer()
                            Text("\(Int((current.progressToNext * 100).rounded()))%")
                                .monospacedDigit()
                        }
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 12) {
                    GlassOrbView(
                        theme: current.theme,
                        diameter: 60,
                        isAnimating: model.isHubAnimationActive
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Collection complete")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Every material is unlocked.")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(alignment: .topTrailing) {
            Circle()
                .fill((current.nextTheme ?? current.theme).secondary.color.opacity(0.16))
                .frame(width: 150, height: 150)
                .blur(radius: 40)
                .offset(x: 40, y: -50)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: HubRadius.card, style: .continuous))
    }

    private var weeklyActivity: some View {
        HubCard {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    HubCardTitle(symbol: "chart.bar", title: "Voice activity")
                    Spacer()
                    Button("Words & Stats →") {
                        model.selectedSection = .insights
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                }

                Chart(Array(model.insights.dailyStats.suffix(7))) { stat in
                    BarMark(
                        x: .value("Day", stat.date, unit: .day),
                        y: .value("Words", stat.words),
                        width: .ratio(0.55)
                    )
                    .foregroundStyle(
                        Calendar.current.isDateInToday(stat.date)
                            ? progression.theme.secondary.color
                            : Color.white.opacity(0.16)
                    )
                    .cornerRadius(5)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) {
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                            .foregroundStyle(Color.primary.opacity(0.45))
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine()
                            .foregroundStyle(HubPalette.border)
                        AxisValueLabel()
                            .foregroundStyle(Color.primary.opacity(0.4))
                    }
                }
                .frame(height: 170)
            }
        }
    }

    private var recentActivity: some View {
        HubCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    HubCardTitle(symbol: "clock.arrow.circlepath", title: "Recent dictations")
                    Spacer()
                    Button("All →") {
                        model.selectedSection = .history
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                }

                if model.historyRecords.isEmpty {
                    HubEmptyState(
                        symbol: "waveform",
                        title: "No dictations yet",
                        message: "Hold Fn and start speaking. Your recent transcripts will appear here."
                    )
                    .frame(height: 174)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(model.historyRecords.prefix(4)).indices, id: \.self) { index in
                            let record = model.historyRecords[index]
                            Button {
                                model.selectedHistoryID = record.id
                                model.selectedSection = .history
                            } label: {
                                HubRecentRow(record: record)
                            }
                            .buttonStyle(.plain)

                            if index < min(3, model.historyRecords.count - 1) {
                                Divider().opacity(0.6)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct HubCardTitle: View {
    let symbol: String
    let title: String

    var body: some View {
        HStack(spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.white.opacity(0.07))
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 0.75)
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 24, height: 24)

            Text(title)
                .font(.system(size: 13, weight: .semibold))
        }
    }
}

private struct HubRecentRow: View {
    let record: DictationRecord

    private var appName: String {
        record.targetApplication?.displayName ?? "Unknown app"
    }

    var body: some View {
        HStack(spacing: 11) {
            Text(String(appName.prefix(2)))
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color.primary.opacity(0.85))
                .frame(width: 30, height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.07))
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.white.opacity(0.07), lineWidth: 0.75)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(record.finalText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text("\(appName) · \(HubFormat.relative(record.createdAt))")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 6)

            Text(record.resolvedOutputMode.compactDisplayName)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(HubModeTint.color(for: record.resolvedOutputMode))
                .padding(.horizontal, 8)
                .frame(height: 20)
                .background(Capsule().fill(Color.white.opacity(0.05)))
                .overlay { Capsule().stroke(Color.white.opacity(0.06), lineWidth: 0.75) }
        }
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }
}

enum HubModeTint {
    static func color(for mode: DictationOutputMode) -> Color {
        switch mode {
        case .prompt:
            return Color(red: 0.79, green: 0.71, blue: 1)
        case .email:
            return Color(red: 0.96, green: 0.78, blue: 0.49)
        case .transcript, .polish:
            return Color.primary.opacity(0.6)
        }
    }
}

private struct HubRecordingHero: View {
    var progression: OrbProgression
    var isAnimationActive: Bool
    var outputMode: DictationOutputMode
    var onSelectOutputMode: (DictationOutputMode) -> Void

    private var level: Int {
        (OrbEvolution.themes.firstIndex { $0.id == progression.theme.id } ?? 0) + 1
    }

    private var modeHelp: String {
        switch outputMode {
        case .transcript, .polish:
            return "Exactly what you said, punctuated and cleaned of hesitations. Nothing is rewritten."
        case .prompt:
            return "Your spoken notes become the clear, actionable prompt a coding agent or chatbot actually wants."
        case .email:
            return "A complete email in your own voice. Say “formel” or “chill” and the tone follows."
        }
    }

    var body: some View {
        HStack(spacing: 28) {
            HubOrbRing(
                progression: progression,
                isAnimationActive: isAnimationActive
            )
            .frame(width: 214, height: 214)

            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Your orb · level \(level) of \(OrbEvolution.themes.count)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                    Text(progression.theme.name)
                        .font(.system(size: 26, weight: .medium))
                        .tracking(-0.7)
                        .foregroundStyle(.white)
                    Text(progression.theme.material.tagline)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                }

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(HubFormat.compact(progression.totalWords))
                        .font(.system(size: 30, weight: .regular))
                        .tracking(-1)
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text(
                        progression.nextTheme == nil
                            ? "words spoken"
                            : "words spoken · \(HubFormat.compact(progression.remainingWords)) to the next orb"
                    )
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.55))
                }

                VStack(alignment: .leading, spacing: 9) {
                    HubOutputModeSwitcher(
                        selection: outputMode,
                        onSelect: onSelectOutputMode
                    )
                    Text(modeHelp)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 360, alignment: .leading)
                }

                HStack(spacing: 8) {
                    HubKeycap("fn")
                    Text("hold to talk")
                    HubKeycap("fn")
                    HubKeycap("space")
                    Text("hands-free")
                    HubKeycap("esc")
                    Text("cancel")
                }
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 24)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: HubRadius.hero, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [HubPalette.cardTop, HubPalette.cardBottom],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                RadialGradient(
                    colors: [
                        progression.theme.secondary.color.opacity(0.16),
                        .clear
                    ],
                    center: UnitPoint(x: 0.16, y: 0.5),
                    startRadius: 0,
                    endRadius: 340
                )
                .clipShape(RoundedRectangle(cornerRadius: HubRadius.hero, style: .continuous))
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: HubRadius.hero, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.12), .white.opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.75
                )
        }
        .shadow(color: .black.opacity(0.45), radius: 24, y: 14)
    }
}

/// The current orb inside a thin ring that fills toward the next material.
private struct HubOrbRing: View {
    var progression: OrbProgression
    var isAnimationActive: Bool

    private var progress: CGFloat {
        progression.nextTheme == nil ? 1 : max(0.002, progression.progressToNext)
    }

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let radius = side / 2 - 3
            let angle = Angle.degrees(Double(progress) * 360 - 90)
            let nextColor = (progression.nextTheme ?? progression.theme).secondary.color

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.06), lineWidth: 2)
                    .padding(3)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        LinearGradient(
                            colors: [progression.theme.secondary.color, nextColor],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .padding(3)

                Circle()
                    .fill(nextColor.opacity(0.35))
                    .frame(width: 10, height: 10)
                    .overlay(Circle().fill(.white).frame(width: 5, height: 5))
                    .offset(
                        x: radius * CGFloat(cos(angle.radians)),
                        y: radius * CGFloat(sin(angle.radians))
                    )

                ReferenceHubVoiceOrb(
                    theme: progression.theme,
                    isAnimationActive: isAnimationActive,
                    diameter: side - 22
                )
            }
            .frame(width: side, height: side)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(progression.theme.name), \(progression.progressLabel)")
    }
}

private struct HubOutputModeSwitcher: View {
    let selection: DictationOutputMode
    let onSelect: (DictationOutputMode) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hoveredMode: DictationOutputMode?

    var body: some View {
        HStack(spacing: 3) {
            ForEach(DictationOutputMode.selectableModes, id: \.self) { mode in
                Button {
                    onSelect(mode)
                } label: {
                    Text(mode.compactDisplayName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(
                            selection == mode
                                ? .white
                                : .white.opacity(0.55)
                        )
                        .frame(minWidth: 64)
                        .padding(.horizontal, 12)
                        .frame(height: 28)
                        .background {
                            if selection == mode {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color(white: 0.17))
                                    .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .stroke(.white.opacity(0.08), lineWidth: 0.75)
                                    }
                            } else {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.white.opacity(hoveredMode == mode ? 0.05 : 0))
                            }
                        }
                        .contentShape(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    hoveredMode = hovering ? mode : nil
                }
                .help("Use \(mode.displayName) for the next dictation")
                .accessibilityLabel("\(mode.displayName) writing mode")
                .accessibilityAddTraits(
                    selection == mode ? .isSelected : []
                )
            }
        }
        .padding(3)
        .background {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(.black.opacity(0.35))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(.white.opacity(0.07), lineWidth: 0.75)
        }
        .fixedSize()
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.16),
            value: selection
        )
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.14),
            value: hoveredMode
        )
    }
}

struct OrbHoverInteraction {
    var pointer = CGPoint(x: 0.5, y: 0.5)
    var targetStrength: CGFloat = 0
    private var transitionStart: TimeInterval = 0
    private var transitionFrom: CGFloat = 0
    private var storedVelocity = CGSize.zero
    private var lastPointerUpdate: TimeInterval?

    func strength(at time: TimeInterval) -> CGFloat {
        guard transitionStart > 0 else {
            return targetStrength
        }
        let duration = targetStrength > transitionFrom ? 0.18 : 0.3
        let progress = max(
            0,
            min(1, CGFloat((time - transitionStart) / duration))
        )
        let easedProgress = progress * progress * (3 - 2 * progress)
        return transitionFrom
            + (targetStrength - transitionFrom) * easedProgress
    }

    func velocity(at time: TimeInterval) -> CGSize {
        guard let lastPointerUpdate else {
            return .zero
        }
        let elapsed = max(0, time - lastPointerUpdate)
        let decay = CGFloat(exp(-elapsed * 7))
        return CGSize(
            width: storedVelocity.width * decay,
            height: storedVelocity.height * decay
        )
    }

    mutating func setActive(
        _ active: Bool,
        pointer newPointer: CGPoint? = nil,
        at time: TimeInterval
    ) {
        if let newPointer {
            if let lastPointerUpdate {
                let elapsed = time - lastPointerUpdate
                let decay = CGFloat(exp(-max(0, elapsed) * 7))
                storedVelocity = CGSize(
                    width: storedVelocity.width * decay,
                    height: storedVelocity.height * decay
                )
                if elapsed >= 0.004, elapsed <= 0.1 {
                    let rawVelocity = CGSize(
                        width: (newPointer.x - pointer.x) / elapsed,
                        height: (newPointer.y - pointer.y) / elapsed
                    )
                    storedVelocity = CGSize(
                        width: storedVelocity.width * 0.65
                            + max(-4, min(4, rawVelocity.width)) * 0.35,
                        height: storedVelocity.height * 0.65
                            + max(-4, min(4, rawVelocity.height)) * 0.35
                    )
                }
            }
            pointer = newPointer
            lastPointerUpdate = time
        }
        let newTarget: CGFloat = active ? 1 : 0
        guard newTarget != targetStrength else {
            return
        }
        transitionFrom = strength(at: time)
        transitionStart = time
        targetStrength = newTarget
    }
}

struct HubOrbAnimationCadence: Equatable {
    var minimumInterval: TimeInterval
    var isPaused: Bool
    var contourDetail: Int

    static func make(
        isAnimationActive: Bool,
        isHovering: Bool,
        reduceMotion: Bool
    ) -> HubOrbAnimationCadence {
        let isPaused = reduceMotion || !isAnimationActive
        return HubOrbAnimationCadence(
            minimumInterval: isHovering ? 1 / 60 : 1 / 15,
            isPaused: isPaused,
            contourDetail: isHovering ? 96 : 56
        )
    }
}

private struct ReferenceHubVoiceOrb: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hoverInteraction = OrbHoverInteraction()
    @State private var isHovering = false
    @State private var hoverSettleTask: Task<Void, Never>?

    var theme: OrbTheme
    var isAnimationActive: Bool

    var diameter: CGFloat = 136

    @ViewBuilder
    var body: some View {
        let cadence = HubOrbAnimationCadence.make(
            isAnimationActive: isAnimationActive,
            isHovering: isHovering,
            reduceMotion: reduceMotion
        )

        Group {
            if cadence.isPaused {
                orb(at: Date(), contourDetail: cadence.contourDetail)
            } else if isHovering {
                TimelineView(
                    .animation(minimumInterval: cadence.minimumInterval)
                ) { timeline in
                    orb(
                        at: timeline.date,
                        contourDetail: cadence.contourDetail
                    )
                }
            } else {
                TimelineView(
                    .periodic(
                        from: .now,
                        by: cadence.minimumInterval
                    )
                ) { timeline in
                    orb(
                        at: timeline.date,
                        contourDetail: cadence.contourDetail
                    )
                }
            }
        }
        .onDisappear {
            hoverSettleTask?.cancel()
        }
    }

    private func orb(
        at date: Date,
        contourDetail: Int
    ) -> some View {
        let time = date.timeIntervalSinceReferenceDate
        let motionTime = time * theme.motionSpeed
        let interactionStrength = reduceMotion
            ? hoverInteraction.targetStrength
            : hoverInteraction.strength(at: time)
        let pointerVelocity = reduceMotion
            ? CGSize.zero
            : hoverInteraction.velocity(at: time)
        let motion = LiquidOrbMotion.sample(
            time: reduceMotion ? 0 : motionTime,
            pointer: hoverInteraction.pointer,
            interactionStrength: interactionStrength,
            pointerVelocity: pointerVelocity,
            sparkleCount: theme.material == .galaxy ? 12 : 0
        )
        let breathing = reduceMotion
            ? 1
            : 1
                + sin(motionTime * 1.18)
                    * theme.breathingAmplitude * 0.7
                + sin(motionTime * 0.47 + 1.3)
                    * theme.breathingAmplitude * 0.3
                + interactionStrength * 0.012
        let drift = reduceMotion
            ? CGSize.zero
            : CGSize(
                width: sin(time * 0.42) * 0.9,
                height: cos(time * 0.36 + 0.8) * 0.75
            )

        return ReferenceLiquidOrbSurface(
            motion: motion,
            theme: theme,
            contourDetail: contourDetail
        )
        .frame(width: diameter, height: diameter)
        .scaleEffect(breathing)
        .offset(x: drift.width, y: drift.height)
        .rotation3DEffect(
            .degrees(Double(-motion.tilt.height * 3.2)),
            axis: (x: 1, y: 0, z: 0)
        )
        .rotation3DEffect(
            .degrees(Double(motion.tilt.width * 3.2)),
            axis: (x: 0, y: 1, z: 0)
        )
        .contentShape(Circle())
        .onContinuousHover { phase in
            switch phase {
            case let .active(location):
                hoverSettleTask?.cancel()
                isHovering = true
                let pointer = CGPoint(
                    x: max(0, min(1, location.x / diameter)),
                    y: max(0, min(1, location.y / diameter))
                )
                hoverInteraction.setActive(
                    true,
                    pointer: pointer,
                    at: Date.timeIntervalSinceReferenceDate
                )
            case .ended:
                hoverInteraction.setActive(
                    false,
                    at: Date.timeIntervalSinceReferenceDate
                )
                hoverSettleTask?.cancel()
                hoverSettleTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(320))
                    guard !Task.isCancelled else {
                        return
                    }
                    isHovering = false
                }
            }
        }
    }
}

struct ReferenceLiquidOrbSurface: View {
    var motion: LiquidOrbMotionSample
    var theme: OrbTheme
    var contourDetail: Int

    var body: some View {
        Canvas(
            opaque: false,
            colorMode: .extendedLinear,
            rendersAsynchronously: true
        ) { context, size in
            GlassOrbRenderer.draw(
                in: &context,
                size: size,
                theme: theme,
                time: TimeInterval(motion.phase),
                cursor: motion.cursor,
                interaction: motion.interactionStrength
            )
        }
    }
}

struct LocalFlowHistoryView: View {
    @ObservedObject var model: LocalFlowHubModel
    @State private var showingClearConfirmation = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HubPageHeader(
                eyebrow: "Your private archive",
                title: "History",
                subtitle: "\(model.filteredHistoryRecords.count) transcripts stored locally"
            ) {
                HStack(spacing: 10) {
                    HubSearchField(text: $model.historySearch, placeholder: "Search transcripts")
                        .frame(width: 250)

                    Button {
                        showingClearConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(HubSecondaryButtonStyle())
                    .disabled(model.historyRecords.isEmpty)
                }
            }

            HubCard(padding: 0) {
                HSplitView {
                    historyList
                        .frame(minWidth: 360, idealWidth: 430)

                    historyDetail
                        .frame(minWidth: 320)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 34)
        .padding(.bottom, 30)
        .confirmationDialog(
            "Clear your history?",
            isPresented: $showingClearConfirmation
        ) {
            Button("Clear all transcripts", role: .destructive) {
                model.clearHistory()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes all locally stored text transcripts.")
        }
    }

    private var historyList: some View {
        Group {
            if model.filteredHistoryRecords.isEmpty {
                HubEmptyState(
                    symbol: model.historySearch.isEmpty ? "clock.arrow.circlepath" : "magnifyingglass",
                    title: model.historySearch.isEmpty ? "No history yet" : "No matching transcripts",
                    message: model.historySearch.isEmpty
                        ? "Your dictations will be saved here automatically."
                        : "Try another word, application name, or phrase."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 9, pinnedViews: .sectionHeaders) {
                        ForEach(model.historyGroups) { group in
                            Section {
                                ForEach(group.records) { record in
                                    HubTranscriptRow(
                                        record: record,
                                        isSelected: model.selectedHistoryID == record.id
                                    ) {
                                        model.selectedHistoryID = record.id
                                    } copy: {
                                        model.copy(record)
                                    }
                                }
                            } header: {
                                Text(HubFormat.groupDate(group.date))
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .tracking(0.8)
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 18)
                                    .padding(.top, 12)
                                    .padding(.bottom, 4)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(HubPalette.card)
                            }
                        }
                    }
                    .padding(.bottom, 14)
                }
            }
        }
        .background(HubPalette.card)
    }

    private var historyDetail: some View {
        Group {
            if let record = model.selectedHistoryRecord {
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(record.targetApplication?.displayName ?? "Unknown app")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(HubPalette.purple)
                                Text(record.createdAt.formatted(date: .long, time: .shortened))
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                model.copy(record)
                            } label: {
                                Label("Copy", systemImage: "doc.on.doc")
                            }
                            .buttonStyle(HubSecondaryButtonStyle())
                        }

                        HStack(spacing: 9) {
                            HubInfoPill(
                                symbol: "textformat.abc",
                                text: "\(DictationInsightsCalculator.wordCount(in: record.finalText)) words"
                            )
                            if let duration = record.durationSeconds {
                                HubInfoPill(
                                    symbol: "timer",
                                    text: HubFormat.preciseDuration(duration)
                                )
                            }
                            if record.resolvedOutputMode == .prompt {
                                HubInfoPill(
                                    symbol: "text.badge.sparkles",
                                    text: "Prompt Mode"
                                )
                            } else if record.resolvedOutputMode == .email {
                                HubInfoPill(
                                    symbol: "envelope.fill",
                                    text: "Mail"
                                )
                            } else if record.resolvedOutputMode == .polish {
                                HubInfoPill(symbol: "sparkles", text: "Lissé (ancien)")
                            }
                        }

                        VStack(alignment: .leading, spacing: 9) {
                            Text("FINAL TRANSCRIPT")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1)
                                .foregroundStyle(.secondary)
                            Text(record.finalText)
                                .font(.system(size: 16, weight: .regular))
                                .textSelection(.enabled)
                                .lineSpacing(5)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        if record.transcribedText != record.finalText {
                            Divider()
                            VStack(alignment: .leading, spacing: 9) {
                                Text("RAW TRANSCRIPTION")
                                    .font(.system(size: 9, weight: .bold))
                                    .tracking(1)
                                    .foregroundStyle(.secondary)
                                Text(record.transcribedText)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                                    .lineSpacing(3)
                            }
                        }
                    }
                    .padding(24)
                }
            } else {
                HubEmptyState(
                    symbol: "text.alignleft",
                    title: "Select a transcript",
                    message: "Choose an item to inspect the full text and metadata."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(HubPalette.softFill.opacity(0.32))
    }
}

private struct HubTranscriptRow: View {
    let record: DictationRecord
    let isSelected: Bool
    let select: () -> Void
    let copy: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: select) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            isSelected
                                ? HubPalette.purple.opacity(0.16)
                                : HubPalette.softFill
                        )
                    Image(systemName: "waveform")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isSelected ? HubPalette.purple : .secondary)
                }
                .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 5) {
                    Text(record.finalText)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 5) {
                        Text(record.createdAt.formatted(date: .omitted, time: .shortened))
                        Text("·")
                        Text(record.targetApplication?.displayName ?? "Unknown app")
                            .lineLimit(1)
                    }
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                }

                Spacer(minLength: 4)

                if isHovering || isSelected {
                    Button(action: copy) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 11, weight: .semibold))
                            .frame(width: 26, height: 26)
                    }
                    .buttonStyle(.plain)
                    .background(HubPalette.softFill, in: RoundedRectangle(cornerRadius: 7))
                }
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(
                        isSelected
                            ? HubPalette.purple.opacity(0.075)
                            : Color.primary.opacity(isHovering ? 0.025 : 0)
                    )
            )
            .overlay {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(
                        isSelected ? HubPalette.purple.opacity(0.3) : .clear,
                        lineWidth: 1
                    )
            }
            .padding(.horizontal, 10)
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}

struct LocalFlowInsightsView: View {
    @ObservedObject var model: LocalFlowHubModel

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HubPageHeader(
                    eyebrow: "Your voice in numbers",
                    title: "Words & Stats",
                    subtitle: "Word counts are kept when transcripts expire · \(HubFormat.trackingSince(model.insights.firstDictationAt))"
                )

                LazyVGrid(columns: columns, spacing: 14) {
                    HubMetricCard(
                        title: "Total words",
                        value: HubFormat.number(model.insights.totalWords),
                        caption: "\(model.insights.totalDictations) dictations",
                        symbol: "text.word.spacing",
                        tint: HubPalette.purple
                    )
                    HubMetricCard(
                        title: "Average speed",
                        value: "\(Int(model.insights.averageWordsPerMinute.rounded())) WPM",
                        caption: "transcribed words · timed sessions",
                        symbol: "gauge.with.dots.needle.67percent",
                        tint: HubPalette.blue
                    )
                    HubMetricCard(
                        title: "Voice time",
                        value: HubFormat.duration(model.insights.totalDurationSeconds),
                        caption: "captured locally",
                        symbol: "mic.fill",
                        tint: HubPalette.cyan
                    )
                    HubMetricCard(
                        title: "Time saved",
                        value: HubFormat.duration(model.insights.estimatedTimeSavedSeconds),
                        caption: "estimate · vs. typing at 40 WPM",
                        symbol: "bolt.fill",
                        tint: .orange
                    )
                    HubMetricCard(
                        title: "Active days",
                        value: "\(model.insights.activeDays)",
                        caption: "\(model.insights.currentStreakDays)-day current streak",
                        symbol: "calendar",
                        tint: .green
                    )
                    HubMetricCard(
                        title: "Typical dictation",
                        value: "\(Int(model.insights.medianDictationWords.rounded())) words",
                        caption: "median · longest \(HubFormat.number(model.insights.longestDictationWords)) words",
                        symbol: "quote.bubble.fill",
                        tint: .pink
                    )
                }

                HStack(alignment: .top, spacing: 16) {
                    activityTrend
                        .frame(maxWidth: .infinity)
                    voiceEquivalent
                        .frame(width: 280)
                }

                HStack(alignment: .top, spacing: 16) {
                    topApplications
                        .frame(maxWidth: .infinity)
                    modeBreakdown
                        .frame(width: 280)
                }
            }
            .padding(.horizontal, 30)
            .padding(.top, 34)
            .padding(.bottom, 36)
        }
    }

    private var activityTrend: some View {
        HubCard {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("14-day activity")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                        Text("Your daily dictated word count")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    weekComparison
                }

                Chart(model.insights.dailyStats) { stat in
                    AreaMark(
                        x: .value("Date", stat.date, unit: .day),
                        y: .value("Words", stat.words)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                HubPalette.purple.opacity(0.34),
                                HubPalette.purple.opacity(0.01)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Date", stat.date, unit: .day),
                        y: .value("Words", stat.words)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(HubPalette.purple)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 2)) {
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                            .foregroundStyle(Color.primary.opacity(0.42))
                        AxisGridLine()
                            .foregroundStyle(.clear)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) {
                        AxisValueLabel()
                            .foregroundStyle(Color.primary.opacity(0.42))
                        AxisGridLine()
                            .foregroundStyle(HubPalette.border)
                    }
                }
                .frame(height: 220)
            }
        }
    }

    private var weekComparison: some View {
        let recent = model.insights.recentWeekWords
        let previous = model.insights.previousWeekWords
        let change = previous > 0
            ? Int((Double(recent - previous) / Double(previous) * 100).rounded())
            : nil

        return VStack(alignment: .trailing, spacing: 4) {
            Text("\(HubFormat.number(recent)) words")
                .font(.system(size: 13, weight: .semibold))
                .monospacedDigit()
            HStack(spacing: 4) {
                if let change, change != 0 {
                    Image(systemName: change > 0 ? "arrow.up.right" : "arrow.down.right")
                        .font(.system(size: 9, weight: .bold))
                }
                Text(weekComparisonCaption(change: change, hasRecentWords: recent > 0))
                    .font(.system(size: 10, weight: .medium))
                    .monospacedDigit()
            }
            .foregroundStyle(.secondary)
        }
    }

    private func weekComparisonCaption(change: Int?, hasRecentWords: Bool) -> String {
        guard let change else {
            return hasRecentWords ? "last 7 days · none the week before" : "last 7 days"
        }
        let sign = change > 0 ? "+" : ""
        return "last 7 days · \(sign)\(change)% vs previous 7"
    }

    private var voiceEquivalent: some View {
        HubCard {
            VStack(alignment: .leading, spacing: 16) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [HubPalette.purple.opacity(0.18), HubPalette.blue.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Image(systemName: "book.pages.fill")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(HubPalette.purple)
                }
                .frame(width: 58, height: 58)

                Text("You have spoken the equivalent of")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)

                Text(equivalentText)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Text("Every word stays in your private, local history.")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
            }
        }
    }

    private var equivalentText: String {
        let words = model.insights.totalWords
        if words >= 50_000 {
            return "\(max(1, words / 50_000)) short books"
        }
        if words >= 500 {
            return "\(max(1, words / 500)) pages"
        }
        if words >= 40 {
            return "\(max(1, words / 40)) messages"
        }
        return "your first page"
    }

    private var topApplications: some View {
        HubCard {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Where your voice works")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Text("Top applications by dictated words")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }

                if model.insights.topApplications.isEmpty {
                    HubEmptyState(
                        symbol: "square.grid.2x2",
                        title: "No app data yet",
                        message: "Application usage appears after your first dictations."
                    )
                    .frame(height: 120)
                } else {
                    let maximum = Double(max(1, model.insights.topApplications.first?.words ?? 1))
                    VStack(spacing: 13) {
                        ForEach(Array(model.insights.topApplications.prefix(6)).indices, id: \.self) { index in
                            let app = model.insights.topApplications[index]
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(HubPalette.purple.opacity(0.1))
                                    Text(String(app.name.prefix(1)).uppercased())
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(HubPalette.purple)
                                }
                                .frame(width: 32, height: 32)

                                VStack(alignment: .leading, spacing: 5) {
                                    HStack {
                                        Text(app.name)
                                            .font(.system(size: 11, weight: .semibold))
                                        Spacer()
                                        Text("\(HubFormat.number(app.words)) words")
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundStyle(.secondary)
                                    }
                                    ProgressView(value: Double(app.words), total: maximum)
                                        .tint(
                                            LinearGradient(
                                                colors: [HubPalette.purple, HubPalette.blue],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var modeBreakdown: some View {
        HubCard {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("How you dictate")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Text("Share of words produced per mode")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }

                if model.insights.modeBreakdown.isEmpty {
                    HubEmptyState(
                        symbol: "slider.horizontal.3",
                        title: "No mode data yet",
                        message: "Mode usage appears after your first dictations."
                    )
                    .frame(height: 120)
                } else {
                    let total = Double(max(1, model.insights.totalWords))
                    VStack(spacing: 13) {
                        ForEach(model.insights.modeBreakdown) { stat in
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(HubPalette.blue.opacity(0.1))
                                    Image(systemName: stat.mode.systemSymbolName)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(HubPalette.blue)
                                }
                                .frame(width: 32, height: 32)

                                VStack(alignment: .leading, spacing: 5) {
                                    HStack {
                                        Text(stat.mode.compactDisplayName)
                                            .font(.system(size: 11, weight: .semibold))
                                        Spacer()
                                        Text("\(Int((Double(stat.words) / total * 100).rounded()))% · \(HubFormat.number(stat.dictations)) dictations")
                                            .font(.system(size: 10, weight: .medium))
                                            .monospacedDigit()
                                            .foregroundStyle(.secondary)
                                    }
                                    ProgressView(value: Double(stat.words), total: total)
                                        .tint(HubPalette.blue)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

struct HubMetricCard: View {
    let title: String
    let value: String
    let caption: String
    let symbol: String
    let tint: Color

    var body: some View {
        HubCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 9) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(Color.white.opacity(0.06), lineWidth: 0.75)
                        Image(systemName: symbol)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(tint)
                    }
                    .frame(width: 24, height: 24)

                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Text(value)
                    .font(.system(size: 24, weight: .regular))
                    .tracking(-0.6)
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(caption)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct HubSearchField: View {
    @Binding var text: String
    let placeholder: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 11))
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 11)
        .frame(height: 34)
        .background(HubPalette.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(HubPalette.border, lineWidth: 1)
        }
    }
}

struct HubEmptyState: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 25, weight: .medium))
                .foregroundStyle(HubPalette.purple.opacity(0.7))
            Text(title)
                .font(.system(size: 13, weight: .semibold))
            Text(message)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 240)
        }
        .padding(20)
    }
}

private struct HubInfoPill: View {
    let symbol: String
    let text: String

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 9)
            .frame(height: 25)
            .background(HubPalette.softFill, in: Capsule())
    }
}

enum HubFormat {
    static func number(_ value: Int) -> String {
        value.formatted(.number.grouping(.automatic))
    }

    static func compact(_ value: Int) -> String {
        value.formatted(.number.notation(.compactName))
    }

    static func duration(_ seconds: TimeInterval) -> String {
        if seconds < 60 {
            return "\(Int(seconds.rounded()))s"
        }
        if seconds < 3_600 {
            return "\(Int((seconds / 60).rounded()))m"
        }
        let hours = Int(seconds / 3_600)
        let minutes = Int((seconds.truncatingRemainder(dividingBy: 3_600)) / 60)
        return minutes > 0 ? "\(hours)h \(minutes)m" : "\(hours)h"
    }

    static func trackingSince(_ date: Date?) -> String {
        guard let date else {
            return "No dictations yet"
        }
        return "since \(date.formatted(.dateTime.day().month(.abbreviated)))"
    }

    static func preciseDuration(_ seconds: TimeInterval) -> String {
        if seconds < 60 {
            return String(format: "%.1fs", seconds)
        }
        return duration(seconds)
    }

    static func groupDate(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "TODAY"
        }
        if calendar.isDateInYesterday(date) {
            return "YESTERDAY"
        }
        return date.formatted(date: .abbreviated, time: .omitted).uppercased()
    }

    static func relative(_ date: Date) -> String {
        if abs(date.timeIntervalSinceNow) < 5 {
            return "just now"
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "en")
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
