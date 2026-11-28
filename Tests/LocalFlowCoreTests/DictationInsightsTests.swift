import Foundation
import XCTest
@testable import LocalFlowCore

final class DictationInsightsTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testCalculatesWordsSpeedTimeSavedAndApplications() {
        let now = Date(timeIntervalSince1970: 1_720_000_000)
        let records = [
            record(
                text: "one two three four",
                createdAt: now,
                duration: 2,
                app: "Messages"
            ),
            record(
                text: "five six",
                createdAt: now.addingTimeInterval(-120),
                duration: 1,
                app: "Messages"
            ),
            record(
                text: "seven eight nine",
                createdAt: now.addingTimeInterval(-86_400),
                duration: 3,
                app: "Terminal"
            )
        ]

        let insights = DictationInsightsCalculator.make(
            records: records,
            now: now,
            calendar: calendar,
            dayCount: 7
        )

        XCTAssertEqual(insights.totalWords, 9)
        XCTAssertEqual(insights.totalDictations, 3)
        XCTAssertEqual(insights.totalDurationSeconds, 6)
        XCTAssertEqual(insights.averageWordsPerMinute, 90, accuracy: 0.001)
        XCTAssertEqual(insights.estimatedTimeSavedSeconds, 7.5, accuracy: 0.001)
        XCTAssertEqual(insights.longestDictationWords, 4)
        XCTAssertEqual(insights.topApplications.first?.name, "Messages")
        XCTAssertEqual(insights.topApplications.first?.words, 6)
    }

    func testBuildsDailySeriesAndCurrentStreak() {
        let today = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_720_000_000))
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: today)!
        let fourDaysAgo = calendar.date(byAdding: .day, value: -4, to: today)!
        let records = [
            record(text: "today words", createdAt: today, duration: 1, app: "Notes"),
            record(text: "yesterday", createdAt: yesterday, duration: 1, app: "Notes"),
            record(text: "two days", createdAt: twoDaysAgo, duration: 1, app: "Notes"),
            record(text: "older", createdAt: fourDaysAgo, duration: 1, app: "Notes")
        ]

        let insights = DictationInsightsCalculator.make(
            records: records,
            now: today,
            calendar: calendar,
            dayCount: 5
        )

        XCTAssertEqual(insights.currentStreakDays, 3)
        XCTAssertEqual(insights.activeDays, 4)
        XCTAssertEqual(insights.dailyStats.count, 5)
        XCTAssertEqual(insights.dailyStats.map(\.words), [1, 0, 2, 1, 2])
    }

    func testYesterdayStillCountsAsAnActiveStreak() {
        let today = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_720_000_000))
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!

        let insights = DictationInsightsCalculator.make(
            records: [record(text: "hello", createdAt: yesterday, duration: 1, app: "Notes")],
            now: today,
            calendar: calendar
        )

        XCTAssertEqual(insights.currentStreakDays, 1)
    }

    func testSpeedUsesTranscriptionRatherThanRewrittenOutput() {
        var value = record(text: "one two three four five six", createdAt: Date(), duration: 2, app: "Notes")
        value.transcribedText = "one two"
        value.polished = true
        let stats = DictationInsightsCalculator.make(records: [value])
        XCTAssertEqual(stats.totalWords, 6)
        XCTAssertEqual(stats.averageWordsPerMinute, 60, accuracy: 0.001)
    }

    func testUnknownAndInvalidDurationsDoNotInflateTimedMetrics() {
        let now = Date()
        var records = [record(text: "one two", createdAt: now, duration: 1, app: "Notes")]
        for duration: TimeInterval? in [nil, 0, -1, .infinity, .nan] {
            var value = record(text: "three four", createdAt: now, duration: 1, app: "Notes")
            value.durationSeconds = duration
            records.append(value)
        }
        let stats = DictationInsightsCalculator.make(records: records)
        XCTAssertEqual(stats.totalDictations, 6)
        XCTAssertEqual(stats.totalWords, 12)
        XCTAssertEqual(stats.totalDurationSeconds, 1)
        XCTAssertEqual(stats.averageWordsPerMinute, 120, accuracy: 0.001)
        XCTAssertEqual(stats.estimatedTimeSavedSeconds, 2, accuracy: 0.001)
        XCTAssertEqual(stats.dailyStats.last?.durationSeconds, 1)
    }

    func testUntimedHistoryDoesNotClaimTimeSavings() {
        var value = record(text: "one two", createdAt: Date(), duration: 1, app: "Notes")
        value.durationSeconds = nil
        let stats = DictationInsightsCalculator.make(records: [value])
        XCTAssertEqual(stats.totalWords, 2)
        XCTAssertEqual(stats.averageWordsPerMinute, 0)
        XCTAssertEqual(stats.estimatedTimeSavedSeconds, 0)
    }

    func testComparesLastSevenDaysWithThePreviousSeven() {
        let today = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_720_000_000))
        let day = { (offset: Int) in self.calendar.date(byAdding: .day, value: -offset, to: today)! }
        let records = [
            record(text: "one two three", createdAt: today, duration: 1, app: "Notes"),
            record(text: "four five", createdAt: day(6), duration: 1, app: "Notes"),
            record(text: "a b c d", createdAt: day(7), duration: 1, app: "Notes"),
            record(text: "e", createdAt: day(13), duration: 1, app: "Notes"),
            record(text: "too old to compare", createdAt: day(14), duration: 1, app: "Notes")
        ]

        let insights = DictationInsightsCalculator.make(records: records, now: today, calendar: calendar)

        XCTAssertEqual(insights.recentWeekWords, 5)
        XCTAssertEqual(insights.previousWeekWords, 5)
    }

    func testBreaksDownWordsByOutputMode() {
        var prompt = record(text: "one two three", createdAt: Date(), duration: 1, app: "Codex")
        prompt.outputMode = .prompt
        var legacyPolish = record(text: "four", createdAt: Date(), duration: 1, app: "Notes")
        legacyPolish.polished = true
        let raw = record(text: "five six", createdAt: Date(), duration: 1, app: "Notes")

        let modes = DictationInsightsCalculator.make(records: [prompt, legacyPolish, raw]).modeBreakdown

        XCTAssertEqual(modes.map(\.mode), [.prompt, .transcript, .polish])
        XCTAssertEqual(modes.map(\.words), [3, 2, 1])
        XCTAssertEqual(modes.map(\.dictations), [1, 1, 1])
    }

    func testReportsTrackingStartAndMedianDictationLength() {
        let start = Date(timeIntervalSince1970: 1_000)
        let records = [
            record(text: "a", createdAt: start.addingTimeInterval(30), duration: 1, app: "Notes"),
            record(text: "a b c", createdAt: start, duration: 1, app: "Notes"),
            record(text: "a b c d e f g h i j", createdAt: start.addingTimeInterval(60), duration: 1, app: "Notes"),
            record(text: String(repeating: "w ", count: 20), createdAt: start.addingTimeInterval(90), duration: 1, app: "Notes")
        ]

        let insights = DictationInsightsCalculator.make(records: records)

        XCTAssertEqual(insights.firstDictationAt, start)
        XCTAssertEqual(insights.medianDictationWords, 6.5, accuracy: 0.001)
        XCTAssertEqual(DictationInsightsCalculator.make(records: Array(records.prefix(3))).medianDictationWords, 3)
        XCTAssertNil(DictationInsights.empty.firstDictationAt)
    }

    func testGroupsApplicationsByBundleIdentifierUsingLatestName() {
        let now = Date()
        let older = record(text: "one two", createdAt: now.addingTimeInterval(-60), duration: 1, app: "Codex", bundle: "com.openai.codex")
        let newer = record(text: "three", createdAt: now, duration: 1, app: "ChatGPT", bundle: "com.openai.codex")
        let other = record(text: "four", createdAt: now, duration: 1, app: "Notes")

        let apps = DictationInsightsCalculator.make(records: [older, newer, other]).topApplications

        XCTAssertEqual(apps.map(\.name), ["ChatGPT", "Notes"])
        XCTAssertEqual(apps.map(\.words), [3, 1])
        XCTAssertEqual(apps.first?.dictations, 2)
    }

    func testMetricsGiveTheSameInsightsAsRecords() {
        let now = Date(timeIntervalSince1970: 1_720_000_000)
        var value = record(text: "one two three", createdAt: now, duration: 2, app: "Notes")
        value.transcribedText = "one two"
        let fromRecords = DictationInsightsCalculator.make(records: [value], now: now, calendar: calendar)
        let fromMetrics = DictationInsightsCalculator.make(
            metrics: [DictationMetric(record: value)],
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(fromMetrics, fromRecords)
    }

    private func record(
        text: String,
        createdAt: Date,
        duration: TimeInterval,
        app: String,
        bundle: String? = nil
    ) -> DictationRecord {
        DictationRecord(
            createdAt: createdAt,
            targetApplication: TargetApplicationInfo(localizedName: app, bundleIdentifier: bundle),
            transcribedText: text,
            finalText: text,
            polished: false,
            durationSeconds: duration
        )
    }
}
