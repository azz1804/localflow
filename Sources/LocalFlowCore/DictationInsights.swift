import Foundation

public struct DictationDayStat: Equatable, Identifiable, Sendable {
    public var date: Date
    public var words: Int
    public var dictations: Int
    public var durationSeconds: TimeInterval

    public var id: Date { date }
}

public struct DictationApplicationStat: Equatable, Identifiable, Sendable {
    public var name: String
    public var bundleIdentifier: String?
    public var words: Int
    public var dictations: Int

    public var id: String { bundleIdentifier ?? name }
}

public struct DictationModeStat: Equatable, Identifiable, Sendable {
    public var mode: DictationOutputMode
    public var words: Int
    public var dictations: Int

    public var id: DictationOutputMode { mode }
}

/// Text-free numbers kept for statistics after a transcript expires.
public struct DictationMetric: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var createdAt: Date
    public var targetApplication: TargetApplicationInfo?
    public var outputMode: DictationOutputMode
    /// Words in the text LocalFlow produced (after any rewriting).
    public var words: Int
    /// Words actually spoken, from the raw transcription.
    public var spokenWords: Int
    public var durationSeconds: TimeInterval?

    public init(record: DictationRecord) {
        id = record.id
        createdAt = record.createdAt
        targetApplication = record.targetApplication
        outputMode = record.resolvedOutputMode
        words = DictationInsightsCalculator.wordCount(in: record.finalText)
        spokenWords = DictationInsightsCalculator.wordCount(in: record.transcribedText)
        durationSeconds = record.durationSeconds
    }
}

public struct DictationInsights: Equatable, Sendable {
    public var totalWords: Int
    public var totalDictations: Int
    public var totalDurationSeconds: TimeInterval
    public var estimatedTimeSavedSeconds: TimeInterval
    public var averageWordsPerMinute: Double
    public var currentStreakDays: Int
    public var activeDays: Int
    public var longestDictationWords: Int
    public var medianDictationWords: Double
    public var firstDictationAt: Date?
    /// Words in the last 7 days (today included) and in the 7 days before.
    public var recentWeekWords: Int
    public var previousWeekWords: Int
    public var dailyStats: [DictationDayStat]
    public var topApplications: [DictationApplicationStat]
    public var modeBreakdown: [DictationModeStat]

    public static let empty = DictationInsights(
        totalWords: 0,
        totalDictations: 0,
        totalDurationSeconds: 0,
        estimatedTimeSavedSeconds: 0,
        averageWordsPerMinute: 0,
        currentStreakDays: 0,
        activeDays: 0,
        longestDictationWords: 0,
        medianDictationWords: 0,
        firstDictationAt: nil,
        recentWeekWords: 0,
        previousWeekWords: 0,
        dailyStats: [],
        topApplications: [],
        modeBreakdown: []
    )
}

public enum DictationInsightsCalculator {
    public static func make(
        records: [DictationRecord],
        now: Date = Date(),
        calendar: Calendar = .current,
        dayCount: Int = 14,
        assumedTypingWordsPerMinute: Double = 40
    ) -> DictationInsights {
        make(
            metrics: records.map(DictationMetric.init(record:)),
            now: now,
            calendar: calendar,
            dayCount: dayCount,
            assumedTypingWordsPerMinute: assumedTypingWordsPerMinute
        )
    }

    public static func make(
        metrics: [DictationMetric],
        now: Date = Date(),
        calendar: Calendar = .current,
        dayCount: Int = 14,
        assumedTypingWordsPerMinute: Double = 40
    ) -> DictationInsights {
        let safeDayCount = max(1, dayCount)
        let totalWords = metrics.reduce(0) { $0 + $1.words }
        // Speed uses spoken words; rewriting can expand or shorten the output.
        // Missing/invalid durations must not inflate speed or time savings.
        let timedMetrics = metrics.filter { validDuration($0.durationSeconds) > 0 }
        let totalDuration = timedMetrics.reduce(0) { $0 + validDuration($1.durationSeconds) }
        let spokenWords = timedMetrics.reduce(0) { $0 + $1.spokenWords }
        let timedOutputWords = timedMetrics.reduce(0) { $0 + $1.words }
        let averageWPM = totalDuration > 0
            ? Double(spokenWords) / (totalDuration / 60)
            : 0
        let typingDuration = assumedTypingWordsPerMinute > 0
            ? Double(timedOutputWords) / assumedTypingWordsPerMinute * 60
            : 0

        var statsByDay: [Date: (words: Int, dictations: Int, duration: TimeInterval)] = [:]
        // Keyed by bundle identifier: an app can be renamed between versions.
        var appStats: [String: (name: String, bundleIdentifier: String?, latest: Date, words: Int, dictations: Int)] = [:]
        var modeStats: [DictationOutputMode: (words: Int, dictations: Int)] = [:]
        var longestDictationWords = 0

        for metric in metrics {
            longestDictationWords = max(longestDictationWords, metric.words)

            let day = calendar.startOfDay(for: metric.createdAt)
            var dayStat = statsByDay[day] ?? (0, 0, 0)
            dayStat.words += metric.words
            dayStat.dictations += 1
            dayStat.duration += validDuration(metric.durationSeconds)
            statsByDay[day] = dayStat

            let appName = metric.targetApplication?.displayName ?? "Unknown app"
            let bundleIdentifier = metric.targetApplication?.bundleIdentifier
                .flatMap { $0.isEmpty ? nil : $0 }
            let appKey = bundleIdentifier ?? appName
            var appStat = appStats[appKey] ?? (appName, bundleIdentifier, metric.createdAt, 0, 0)
            if metric.createdAt >= appStat.latest {
                appStat.name = appName
                appStat.latest = metric.createdAt
            }
            appStat.words += metric.words
            appStat.dictations += 1
            appStats[appKey] = appStat

            var modeStat = modeStats[metric.outputMode] ?? (0, 0)
            modeStat.words += metric.words
            modeStat.dictations += 1
            modeStats[metric.outputMode] = modeStat
        }

        let today = calendar.startOfDay(for: now)
        let dailyStats = (0..<safeDayCount).reversed().compactMap { offset -> DictationDayStat? in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else {
                return nil
            }
            let stat = statsByDay[date] ?? (0, 0, 0)
            return DictationDayStat(
                date: date,
                words: stat.words,
                dictations: stat.dictations,
                durationSeconds: stat.duration
            )
        }

        func words(fromDaysAgo newest: Int, through oldest: Int) -> Int {
            (newest...oldest).reduce(0) { total, offset in
                guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else {
                    return total
                }
                return total + (statsByDay[date]?.words ?? 0)
            }
        }

        let activeDates = Set(statsByDay.keys)
        let streakStart: Date?
        if activeDates.contains(today) {
            streakStart = today
        } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
                  activeDates.contains(yesterday) {
            streakStart = yesterday
        } else {
            streakStart = nil
        }

        var streak = 0
        var cursor = streakStart
        while let date = cursor, activeDates.contains(date) {
            streak += 1
            cursor = calendar.date(byAdding: .day, value: -1, to: date)
        }

        let topApplications = appStats.values
            .map { stats in
                DictationApplicationStat(
                    name: stats.name,
                    bundleIdentifier: stats.bundleIdentifier,
                    words: stats.words,
                    dictations: stats.dictations
                )
            }
            .sorted {
                if $0.words == $1.words {
                    return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                }
                return $0.words > $1.words
            }

        let modeBreakdown = modeStats
            .map { mode, stats in
                DictationModeStat(mode: mode, words: stats.words, dictations: stats.dictations)
            }
            .sorted {
                if $0.words == $1.words {
                    return $0.mode.rawValue < $1.mode.rawValue
                }
                return $0.words > $1.words
            }

        return DictationInsights(
            totalWords: totalWords,
            totalDictations: metrics.count,
            totalDurationSeconds: totalDuration,
            estimatedTimeSavedSeconds: max(0, typingDuration - totalDuration),
            averageWordsPerMinute: averageWPM,
            currentStreakDays: streak,
            activeDays: activeDates.count,
            longestDictationWords: longestDictationWords,
            medianDictationWords: median(metrics.map(\.words)),
            firstDictationAt: metrics.map(\.createdAt).min(),
            recentWeekWords: words(fromDaysAgo: 0, through: 6),
            previousWeekWords: words(fromDaysAgo: 7, through: 13),
            dailyStats: dailyStats,
            topApplications: topApplications,
            modeBreakdown: modeBreakdown
        )
    }

    private static func median(_ values: [Int]) -> Double {
        guard !values.isEmpty else { return 0 }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return Double(sorted[middle - 1] + sorted[middle]) / 2
        }
        return Double(sorted[middle])
    }

    private static func validDuration(_ duration: TimeInterval?) -> TimeInterval {
        guard let duration, duration.isFinite, duration > 0 else { return 0 }
        return duration
    }

    public static func wordCount(in text: String) -> Int {
        text.split(whereSeparator: { $0.isWhitespace }).count
    }
}
