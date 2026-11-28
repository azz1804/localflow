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
                    HStack(spacing: 8) {
                        Button {
                            model.refresh()
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .frame(width: 16, height: 16)
                        }
                        .buttonStyle(HubSecondaryButtonStyle())
                        .help("Refresh")

                        Button {
                            model.copyLastTranscript()
                        } label: {
                            Label("Copy last transcript", systemImage: "doc.on.doc")
                        }
                        .buttonStyle(HubPrimaryButtonStyle())
                        .disabled(model.historyRecords.isEmpty)
                    }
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
    @State private var modeFilter: HistoryModeFilter = .all
    @State private var showsSpokenText = false

    enum HistoryModeFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case raw = "Raw"
        case prompt = "Prompt"
        case mail = "Mail"

        var id: String { rawValue }

        func matches(_ mode: DictationOutputMode) -> Bool {
            switch self {
            case .all:
                return true
            case .raw:
                return mode == .transcript || mode == .polish
            case .prompt:
                return mode == .prompt
            case .mail:
                return mode == .email
            }
        }
    }

    private var groups: [LocalFlowHistoryGroup] {
        model.historyGroups.compactMap { group in
            let records = group.records.filter {
                modeFilter.matches($0.resolvedOutputMode)
            }
            return records.isEmpty
                ? nil
                : LocalFlowHistoryGroup(date: group.date, records: records)
        }
    }

    private var visibleCount: Int {
        groups.reduce(0) { $0 + $1.records.count }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HubPageHeader(
                eyebrow: "Your private archive",
                title: "History",
                subtitle: "\(visibleCount) dictations on this Mac · text only, audio is deleted after transcription"
            ) {
                Button {
                    showingClearConfirmation = true
                } label: {
                    Label("Clear", systemImage: "trash")
                }
                .buttonStyle(HubSecondaryButtonStyle())
                .disabled(model.historyRecords.isEmpty)
            }

            HStack(spacing: 10) {
                HubSearchField(text: $model.historySearch, placeholder: "Search words, apps…")
                    .frame(maxWidth: .infinity)
                HubSegmentedControl(
                    options: HistoryModeFilter.allCases,
                    selection: $modeFilter,
                    title: \.rawValue
                )
            }

            HStack(alignment: .top, spacing: 14) {
                HubCard(padding: 6) {
                    historyList
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(width: 380)
                .frame(maxHeight: .infinity)

                HubCard(padding: 0) {
                    historyDetail
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 30)
        .padding(.top, 28)
        .padding(.bottom, 28)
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
        .onChange(of: model.selectedHistoryID) { _ in
            showsSpokenText = false
        }
    }

    private var historyList: some View {
        Group {
            if groups.isEmpty {
                HubEmptyState(
                    symbol: model.historySearch.isEmpty && modeFilter == .all ? "clock.arrow.circlepath" : "magnifyingglass",
                    title: model.historySearch.isEmpty && modeFilter == .all ? "No history yet" : "No matching transcripts",
                    message: model.historySearch.isEmpty && modeFilter == .all
                        ? "Your dictations will be saved here automatically."
                        : "Try another word, application name, or mode."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(groups) { group in
                            Text(HubFormat.groupDate(group.date).uppercased())
                                .font(.system(size: 9.5, weight: .semibold))
                                .tracking(1)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 12)
                                .padding(.top, 12)
                                .padding(.bottom, 4)

                            ForEach(group.records) { record in
                                HubTranscriptRow(
                                    record: record,
                                    isSelected: model.selectedHistoryRecord?.id == record.id
                                ) {
                                    model.selectedHistoryID = record.id
                                } copy: {
                                    model.copy(record)
                                }
                            }
                        }
                    }
                    .padding(.bottom, 8)
                }
            }
        }
    }

    private var historyDetail: some View {
        Group {
            if let record = model.selectedHistoryRecord {
                let hasSpokenVersion = record.transcribedText != record.finalText
                let words = DictationInsightsCalculator.wordCount(in: record.finalText)
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack(alignment: .center, spacing: 12) {
                            HubAppTile(name: record.targetApplication?.displayName ?? "Unknown app", size: 40)

                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(record.targetApplication?.displayName ?? "Unknown app") · \(record.resolvedOutputMode.compactDisplayName)")
                                    .font(.system(size: 15, weight: .semibold))
                                Text(record.createdAt.formatted(date: .long, time: .shortened))
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }

                            Spacer(minLength: 8)

                            HStack(spacing: 6) {
                                HubInfoPill(symbol: "text.alignleft", text: "\(words) words")
                                if let duration = record.durationSeconds, duration > 0 {
                                    HubInfoPill(symbol: "timer", text: HubFormat.preciseDuration(duration))
                                    HubInfoPill(
                                        symbol: "speedometer",
                                        text: "\(Int((Double(words) / duration * 60).rounded())) wpm"
                                    )
                                }
                            }
                        }

                        if hasSpokenVersion {
                            HStack(spacing: 18) {
                                detailTab("Pasted text", isSelected: !showsSpokenText) {
                                    showsSpokenText = false
                                }
                                detailTab("What you said", isSelected: showsSpokenText) {
                                    showsSpokenText = true
                                }
                                Spacer()
                            }
                            .overlay(alignment: .bottom) {
                                Rectangle().fill(HubPalette.border).frame(height: 1)
                            }
                        }

                        Text(showsSpokenText && hasSpokenVersion ? record.transcribedText : record.finalText)
                            .font(.system(size: 14))
                            .foregroundStyle(showsSpokenText ? .secondary : .primary)
                            .textSelection(.enabled)
                            .lineSpacing(5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(18)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.black.opacity(0.28))
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(HubPalette.border, lineWidth: 0.75)
                            }

                        let unknown = model.unknownWords(in: record)
                        if !unknown.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Words LocalFlow didn't know. Add them so they're always spelled right.")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                HubFlowLayout(spacing: 6) {
                                    ForEach(unknown, id: \.self) { word in
                                        Button {
                                            model.addDictionaryTerms([word], save: true)
                                        } label: {
                                            Text("+ \(word)")
                                                .font(.system(size: 11, weight: .medium))
                                                .padding(.horizontal, 10)
                                                .frame(height: 26)
                                                .background(Capsule().fill(Color.white.opacity(0.06)))
                                                .overlay {
                                                    Capsule().stroke(Color.white.opacity(0.16), style: StrokeStyle(lineWidth: 0.75, dash: [3, 2]))
                                                }
                                        }
                                        .buttonStyle(.plain)
                                        .help("Add \(word) to the dictionary")
                                    }
                                }
                            }
                        }

                        HStack(spacing: 8) {
                            Button {
                                model.copy(record)
                            } label: {
                                Label("Copy", systemImage: "doc.on.doc")
                            }
                            .buttonStyle(HubPrimaryButtonStyle())
                            Spacer()
                        }
                        .padding(.top, 4)
                        .overlay(alignment: .top) {
                            Rectangle().fill(HubPalette.border).frame(height: 1).offset(y: -10)
                        }
                    }
                    .padding(22)
                }
            } else {
                HubEmptyState(
                    symbol: "text.alignleft",
                    title: "Select a transcript",
                    message: "Choose an item to see the full text and what you actually said."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func detailTab(
        _ title: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isSelected ? .primary : .secondary)
                .padding(.bottom, 9)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(isSelected ? Color.primary : .clear)
                        .frame(height: 2)
                }
        }
        .buttonStyle(.plain)
    }
}

/// A rounded square with the first letters of an application's name.
struct HubAppTile: View {
    let name: String
    var size: CGFloat = 30

    var body: some View {
        Text(String(name.prefix(2)))
            .font(.system(size: size * 0.34, weight: .semibold))
            .foregroundStyle(Color.primary.opacity(0.85))
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(Color.white.opacity(0.07))
            )
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .stroke(Color.white.opacity(0.07), lineWidth: 0.75)
            }
    }
}

/// A macOS-style segmented control drawn to match the Hub.
struct HubSegmentedControl<Option: Hashable & Identifiable>: View {
    let options: [Option]
    @Binding var selection: Option
    let title: KeyPath<Option, String>

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options) { option in
                let isSelected = option == selection
                Button {
                    selection = option
                } label: {
                    Text(option[keyPath: title])
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(isSelected ? .white : .white.opacity(0.55))
                        .padding(.horizontal, 12)
                        .frame(height: 26)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(Color(white: 0.17))
                                    .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .stroke(.white.opacity(0.08), lineWidth: 0.75)
                                    }
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.black.opacity(0.3))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(HubPalette.border, lineWidth: 0.75)
        }
        .fixedSize()
    }
}

private struct HubTranscriptRow: View {
    let record: DictationRecord
    let isSelected: Bool
    let select: () -> Void
    let copy: () -> Void

    @State private var isHovering = false

    private var appName: String {
        record.targetApplication?.displayName ?? "Unknown app"
    }

    var body: some View {
        Button(action: select) {
            HStack(alignment: .center, spacing: 11) {
                HubAppTile(name: appName, size: 30)

                VStack(alignment: .leading, spacing: 3) {
                    Text(record.finalText)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .multilineTextAlignment(.leading)

                    Text("\(record.createdAt.formatted(date: .omitted, time: .shortened)) · \(appName) · \(DictationInsightsCalculator.wordCount(in: record.finalText)) words")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                if isHovering {
                    Button(action: copy) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 10, weight: .semibold))
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.plain)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
                    .help("Copy")
                } else {
                    Text(record.resolvedOutputMode.compactDisplayName)
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(HubModeTint.color(for: record.resolvedOutputMode))
                        .padding(.horizontal, 7)
                        .frame(height: 19)
                        .background(Capsule().fill(Color.white.opacity(0.05)))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        isSelected
                            ? Color.white.opacity(0.075)
                            : Color.white.opacity(isHovering ? 0.03 : 0)
                    )
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.12) : .clear, lineWidth: 0.75)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}

struct LocalFlowInsightsView: View {
    @ObservedObject var model: LocalFlowHubModel
    @State private var previewedThemeID: String?
    @State private var period: Period = .twoWeeks

    enum Period: String, CaseIterable, Identifiable {
        case week = "7 days"
        case twoWeeks = "14 days"

        var id: String { rawValue }
        var days: Int { self == .week ? 7 : 14 }
    }

    private let columns = [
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

    private var accent: Color {
        progression.theme.secondary.color
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HubPageHeader(
                    eyebrow: "Your voice in numbers",
                    title: "Words & Stats",
                    subtitle: "Every word you speak feeds your orb · counts are kept when transcripts expire"
                ) {
                    HubSegmentedControl(
                        options: Period.allCases,
                        selection: $period,
                        title: \.rawValue
                    )
                }

                orbJourney

                LazyVGrid(columns: columns, spacing: 14) {
                    HubMetricCard(
                        title: "Total words",
                        value: HubFormat.number(model.insights.totalWords),
                        caption: "\(model.insights.totalDictations) dictations · \(HubFormat.trackingSince(model.insights.firstDictationAt))",
                        symbol: "text.alignleft",
                        tint: .secondary
                    )
                    HubMetricCard(
                        title: "Average speed",
                        value: "\(Int(model.insights.averageWordsPerMinute.rounded())) wpm",
                        caption: "transcribed words · timed sessions",
                        symbol: "gauge.with.dots.needle.67percent",
                        tint: .secondary
                    )
                    HubMetricCard(
                        title: "Voice time",
                        value: HubFormat.duration(model.insights.totalDurationSeconds),
                        caption: "captured locally",
                        symbol: "mic",
                        tint: .secondary
                    )
                    HubMetricCard(
                        title: "Time saved",
                        value: HubFormat.duration(model.insights.estimatedTimeSavedSeconds),
                        caption: "vs. typing at 40 wpm",
                        symbol: "hourglass",
                        tint: .secondary
                    )
                    HubMetricCard(
                        title: "Active days",
                        value: "\(model.insights.activeDays)",
                        caption: "\(model.insights.currentStreakDays)-day current streak",
                        symbol: "calendar",
                        tint: .secondary
                    )
                    HubMetricCard(
                        title: "Typical dictation",
                        value: "\(Int(model.insights.medianDictationWords.rounded())) words",
                        caption: "median · longest \(HubFormat.number(model.insights.longestDictationWords)) words",
                        symbol: "quote.bubble",
                        tint: .secondary
                    )
                }

                activityTrend

                HStack(alignment: .top, spacing: 14) {
                    topApplications
                        .frame(maxWidth: .infinity)
                    modeBreakdown
                        .frame(width: 300)
                }
            }
            .padding(.horizontal, 30)
            .padding(.top, 28)
            .padding(.bottom, 36)
        }
    }

    // MARK: Orb journey

    private var orbJourney: some View {
        let current = progression
        let unlockedCount = OrbEvolution.themes.filter {
            current.totalWords >= $0.unlockWords
        }.count
        let previewed = OrbEvolution.themes.first { $0.id == previewedThemeID } ?? current.theme

        return HubCard(padding: 22) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .firstTextBaseline) {
                    HubCardTitle(symbol: "circle.hexagongrid", title: "Orb journey")
                    Spacer()
                    Text("\(unlockedCount) of \(OrbEvolution.themes.count) materials unlocked")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    ZStack(alignment: .top) {
                        GeometryReader { proxy in
                            let step = proxy.size.width / CGFloat(OrbEvolution.themes.count)
                            let filled = step * (CGFloat(max(0, unlockedCount - 1)) + (current.nextTheme == nil ? 0 : current.progressToNext))
                            ZStack(alignment: .leading) {
                                Rectangle()
                                    .fill(Color.white.opacity(0.08))
                                    .frame(width: max(0, proxy.size.width - step), height: 1)
                                Rectangle()
                                    .fill(Color.white.opacity(0.7))
                                    .frame(width: max(0, min(proxy.size.width - step, filled)), height: 1)
                            }
                            .offset(x: step / 2, y: 30)
                        }

                        HStack(spacing: 0) {
                            ForEach(OrbEvolution.themes) { theme in
                                let unlocked = current.totalWords >= theme.unlockWords
                                let isPreviewed = theme.id == previewed.id
                                Button {
                                    previewedThemeID = theme.id
                                } label: {
                                    VStack(spacing: 7) {
                                        GlassOrbView(
                                            theme: theme,
                                            diameter: isPreviewed ? 60 : 50,
                                            isAnimating: model.isHubAnimationActive && isPreviewed
                                        )
                                        .saturation(unlocked ? 1 : 0.1)
                                        .brightness(unlocked ? 0 : -0.25)
                                        .frame(height: 62)

                                        Text(theme.name)
                                            .font(.system(size: 10, weight: isPreviewed ? .semibold : .medium))
                                            .foregroundStyle(unlocked || isPreviewed ? .primary : .secondary)
                                            .lineLimit(1)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(
                                                Capsule().fill(isPreviewed ? Color.white.opacity(0.1) : .clear)
                                            )
                                        Text(theme.unlockWords == 0 ? "Start" : HubFormat.compact(theme.unlockWords))
                                            .font(.system(size: 9))
                                            .foregroundStyle(.secondary)
                                    }
                                    .frame(width: 84)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(
                                    unlocked
                                        ? "\(theme.name), unlocked"
                                        : "\(theme.name), locked, unlocks at \(theme.unlockWords) words"
                                )
                            }
                        }
                    }
                    .frame(width: 84 * CGFloat(OrbEvolution.themes.count))
                }

                HStack(spacing: 20) {
                    GlassOrbView(
                        theme: previewed,
                        diameter: 92,
                        isAnimating: model.isHubAnimationActive
                    )
                    .saturation(current.totalWords >= previewed.unlockWords ? 1 : 0.35)

                    VStack(alignment: .leading, spacing: 5) {
                        Text(journeyStatus(for: previewed, current: current))
                            .font(.system(size: 9.5, weight: .semibold))
                            .tracking(1)
                            .foregroundStyle(.secondary)
                        Text(previewed.name)
                            .font(.system(size: 22, weight: .medium))
                            .tracking(-0.5)
                        Text(previewed.material.tagline)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                        Text(journeyHint(for: previewed, current: current))
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.black.opacity(0.25))
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(HubPalette.border, lineWidth: 0.75)
                }
            }
        }
    }

    private func journeyStatus(for theme: OrbTheme, current: OrbProgression) -> String {
        if theme.id == current.theme.id {
            return "ACTIVE ORB"
        }
        if current.totalWords >= theme.unlockWords {
            return "UNLOCKED"
        }
        return "LOCKED · UNLOCKS AT \(HubFormat.number(theme.unlockWords)) WORDS"
    }

    private func journeyHint(for theme: OrbTheme, current: OrbProgression) -> String {
        if theme.id == current.theme.id {
            return "Your current orb. It breathes on Home and listens in the recording bar."
        }
        if current.totalWords >= theme.unlockWords {
            return "Already unlocked. Pick it in Settings › Orb Lab."
        }
        let remaining = theme.unlockWords - current.totalWords
        let perDay = Double(model.insights.recentWeekWords) / 7
        guard perDay >= 1 else {
            return "\(HubFormat.number(remaining)) words to go."
        }
        let days = Int((Double(remaining) / perDay).rounded(.up))
        return "\(HubFormat.number(remaining)) words to go — about \(days) \(days == 1 ? "day" : "days") at your 7-day pace."
    }

    // MARK: Activity

    private var activityTrend: some View {
        HubCard {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    HubCardTitle(symbol: "chart.xyaxis.line", title: "\(period.days)-day activity")
                    Spacer()
                    weekComparison
                }

                Chart(Array(model.insights.dailyStats.suffix(period.days))) { stat in
                    AreaMark(
                        x: .value("Date", stat.date, unit: .day),
                        y: .value("Words", stat.words)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [accent.opacity(0.3), accent.opacity(0.01)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Date", stat.date, unit: .day),
                        y: .value("Words", stat.words)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(accent)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: period == .week ? 1 : 2)) {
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
                .frame(height: 200)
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

    // MARK: Breakdown

    private var topApplications: some View {
        HubCard {
            VStack(alignment: .leading, spacing: 16) {
                HubCardTitle(symbol: "square.grid.2x2", title: "Where you speak")

                if model.insights.topApplications.isEmpty {
                    HubEmptyState(
                        symbol: "square.grid.2x2",
                        title: "No app data yet",
                        message: "Application usage appears after your first dictations."
                    )
                    .frame(height: 120)
                } else {
                    let maximum = CGFloat(max(1, model.insights.topApplications.first?.words ?? 1))
                    VStack(spacing: 12) {
                        ForEach(Array(model.insights.topApplications.prefix(6)).indices, id: \.self) { index in
                            let app = model.insights.topApplications[index]
                            HStack(spacing: 12) {
                                HubAppTile(name: app.name, size: 28)
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(app.name)
                                            .font(.system(size: 12, weight: .medium))
                                        Spacer()
                                        Text("\(HubFormat.number(app.words)) words")
                                            .font(.system(size: 10, weight: .medium))
                                            .monospacedDigit()
                                            .foregroundStyle(.secondary)
                                    }
                                    HubBar(fraction: CGFloat(app.words) / maximum, color: Color.white.opacity(0.75))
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
            VStack(alignment: .leading, spacing: 16) {
                HubCardTitle(symbol: "slider.horizontal.3", title: "How you write")

                if model.insights.modeBreakdown.isEmpty {
                    HubEmptyState(
                        symbol: "slider.horizontal.3",
                        title: "No mode data yet",
                        message: "Mode usage appears after your first dictations."
                    )
                    .frame(height: 120)
                } else {
                    let total = CGFloat(max(1, model.insights.modeBreakdown.reduce(0) { $0 + $1.words }))
                    GeometryReader { proxy in
                        let gaps = CGFloat(max(0, model.insights.modeBreakdown.count - 1)) * 3
                        let available: CGFloat = max(0, proxy.size.width - gaps)
                        HStack(spacing: 3) {
                            ForEach(model.insights.modeBreakdown) { stat in
                                let share: CGFloat = CGFloat(stat.words) / total
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(HubModeTint.color(for: stat.mode))
                                    .frame(width: max(3, available * share))
                            }
                        }
                    }
                    .frame(height: 10)
                    .clipShape(Capsule())

                    VStack(spacing: 10) {
                        ForEach(model.insights.modeBreakdown) { stat in
                            HStack(spacing: 9) {
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(HubModeTint.color(for: stat.mode))
                                    .frame(width: 10, height: 10)
                                Text(stat.mode.compactDisplayName)
                                    .font(.system(size: 12, weight: .medium))
                                Spacer()
                                Text("\(HubFormat.number(stat.words)) words · \(Int((CGFloat(stat.words) / total * 100).rounded()))%")
                                    .font(.system(size: 10, weight: .medium))
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Text("Median dictation: \(Int(model.insights.medianDictationWords.rounded())) words.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// A thin horizontal bar used for breakdowns.
struct HubBar: View {
    let fraction: CGFloat
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.07))
                Capsule()
                    .fill(color)
                    .frame(width: max(3, proxy.size.width * max(0, min(1, fraction))))
            }
        }
        .frame(height: 4)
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
        .padding(.horizontal, 12)
        .frame(height: 34)
        .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(HubPalette.border, lineWidth: 0.75)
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
                .font(.system(size: 22, weight: .regular))
                .foregroundStyle(.secondary)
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
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 9)
            .frame(height: 24)
            .background(Color.white.opacity(0.06), in: Capsule())
            .overlay { Capsule().stroke(HubPalette.border, lineWidth: 0.75) }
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
