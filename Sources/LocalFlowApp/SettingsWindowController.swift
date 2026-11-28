import AppKit
import LocalFlowCore
import SwiftUI

struct LocalFlowDiagnosticInfo: Equatable {
    var hotkeyStatus: String
    var lastHotkey: String
    var accessibilityStatus: String
    var inputMonitoringStatus: String
    var fnGlobeAction: String
    var envPath: String
    var dictionaryPath: String
    var historyPath: String
    var localDataPath: String
    var logPath: String
    var appPath: String
}

enum LocalFlowHubSection: String, CaseIterable, Identifiable {
    case home
    case history
    case insights
    case dictionary
    case interface
    case settings
    case diagnostics

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home:
            return "Home"
        case .history:
            return "History"
        case .insights:
            return "Words & Stats"
        case .dictionary:
            return "Dictionary"
        case .interface:
            return "Interface"
        case .settings:
            return "Settings"
        case .diagnostics:
            return "Diagnostics"
        }
    }

    var symbol: String {
        switch self {
        case .home:
            return "house"
        case .history:
            return "clock.arrow.circlepath"
        case .insights:
            return "chart.bar"
        case .dictionary:
            return "character.book.closed"
        case .interface:
            return "rectangle.on.rectangle"
        case .settings:
            return "slider.horizontal.3"
        case .diagnostics:
            return "waveform.path.ecg"
        }
    }
}

struct LocalFlowHistoryGroup: Identifiable {
    var date: Date
    var records: [DictationRecord]

    var id: Date { date }
}

@MainActor
final class LocalFlowHubModel: ObservableObject {
    @Published var selectedSection: LocalFlowHubSection = .home
    @Published var isHubAnimationActive = false
    @Published var configuration = AppConfiguration()
    @Published var apiKey = ""
    @Published var historyRecords: [DictationRecord] = []
    @Published var insights = DictationInsights.empty
    @Published var historySearch = ""
    @Published var selectedHistoryID: UUID?
    @Published var termsText = ""
    @Published var replacementsText = ""
    @Published var diagnosticInfo: LocalFlowDiagnosticInfo?
    @Published var statusMessage = ""
    @Published var statusIsError = false
    @Published var updatePresentation: LocalFlowUpdatePresentation = .hidden
    @Published var recordingBarIsCompact = UserDefaults.standard.bool(
        forKey: "floatingBarIsCompact"
    )

    var saveSettingsHandler: ((AppConfiguration) -> Result<Void, Error>)?
    var outputModeChangeHandler: ((DictationOutputMode) -> Result<Void, Error>)?
    var saveDictionaryHandler: ((PersonalDictionary) -> Result<Void, Error>)?
    var clearHistoryHandler: (() -> Result<Void, Error>)?
    var refreshHandler: (() -> Void)?
    var requestAccessibilityHandler: (() -> Void)?
    var requestInputMonitoringHandler: (() -> Void)?
    var openSupportFolderHandler: (() -> Void)?
    var openDiagnosticLogHandler: (() -> Void)?
    var retryHotkeysHandler: (() -> Void)?
    var installUpdateHandler: ((LocalFlowAvailableUpdate) -> Void)?
    var recordingBarStyleHandler: ((Bool) -> Void)?

    private var statusTask: Task<Void, Never>?
    /// Includes dictations whose transcript expired; statistics use these.
    private var historyMetrics: [DictationMetric] = []

    var filteredHistoryRecords: [DictationRecord] {
        let query = historySearch.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            return historyRecords
        }

        return historyRecords.filter { record in
            record.finalText.localizedCaseInsensitiveContains(query)
                || record.transcribedText.localizedCaseInsensitiveContains(query)
                || (record.targetApplication?.displayName.localizedCaseInsensitiveContains(query) == true)
        }
    }

    var historyGroups: [LocalFlowHistoryGroup] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filteredHistoryRecords) {
            calendar.startOfDay(for: $0.createdAt)
        }
        return grouped.keys.sorted(by: >).map { date in
            LocalFlowHistoryGroup(
                date: date,
                records: grouped[date, default: []].sorted { $0.createdAt > $1.createdAt }
            )
        }
    }

    var selectedHistoryRecord: DictationRecord? {
        guard let selectedHistoryID else {
            return filteredHistoryRecords.first
        }
        return historyRecords.first { $0.id == selectedHistoryID }
    }

    func update(
        configuration: AppConfiguration,
        dictionary: PersonalDictionary,
        historyRecords: [DictationRecord],
        historyMetrics: [DictationMetric],
        diagnosticInfo: LocalFlowDiagnosticInfo
    ) {
        self.configuration = configuration
        apiKey = configuration.openAIAPIKey ?? ""
        self.historyRecords = historyRecords
        self.historyMetrics = historyMetrics
        insights = DictationInsightsCalculator.make(metrics: historyMetrics)
        self.diagnosticInfo = diagnosticInfo
        termsText = dictionary.terms.joined(separator: "\n")
        replacementsText = dictionary.replacements
            .sorted { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }
            .map { "\($0.key) = \($0.value)" }
            .joined(separator: "\n")

        if selectedHistoryID == nil || !historyRecords.contains(where: { $0.id == selectedHistoryID }) {
            selectedHistoryID = historyRecords.first?.id
        }
    }

    func insertHistoryRecord(_ record: DictationRecord) {
        historyRecords.removeAll { $0.id == record.id }
        historyRecords.insert(record, at: 0)
        historyMetrics.removeAll { $0.id == record.id }
        historyMetrics.insert(DictationMetric(record: record), at: 0)
        insights = DictationInsightsCalculator.make(metrics: historyMetrics)
        selectedHistoryID = record.id
    }

    func showInsertionOutcome(_ outcome: TextInsertionOutcome) {
        switch outcome {
        case .pasted:
            showStatus("Pasted · saved to History")
        case .copiedToClipboard:
            showStatus("No text field selected · copied and saved to History")
        }
    }

    func selectOutputMode(_ mode: DictationOutputMode) {
        guard configuration.outputMode != mode else {
            return
        }

        let previousMode = configuration.outputMode
        configuration.outputMode = mode
        switch outputModeChangeHandler?(mode) ?? .success(()) {
        case .success:
            showStatus("\(mode.displayName) active")
        case let .failure(error):
            configuration.outputMode = previousMode
            showStatus(error.localizedDescription, isError: true)
        }
    }

    func saveSettings() {
        var updated = configuration
        updated.openAIAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.promptModel = updated.promptModel.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if updated.promptModel.isEmpty {
            updated.promptModel = "gpt-5.6-luna"
        }
        updated.historyRetentionDays = max(0, updated.historyRetentionDays)
        updated.pasteRestoreDelayMilliseconds = max(0, updated.pasteRestoreDelayMilliseconds)
        let validOrbThemeIDs = Set(
            OrbEvolution.themes.map(\.id) + ["automatic"]
        )
        if !validOrbThemeIDs.contains(updated.orbThemeOverride) {
            updated.orbThemeOverride = "automatic"
        }

        switch saveSettingsHandler?(updated) ?? .success(()) {
        case .success:
            configuration = updated
            showStatus("Settings saved")
        case let .failure(error):
            showStatus(error.localizedDescription, isError: true)
        }
    }

    func saveDictionary() {
        do {
            let dictionary = try parsedDictionary()
            switch saveDictionaryHandler?(dictionary) ?? .success(()) {
            case .success:
                showStatus("Dictionary saved")
            case let .failure(error):
                showStatus(error.localizedDescription, isError: true)
            }
        } catch {
            showStatus(error.localizedDescription, isError: true)
        }
    }

    func clearHistory() {
        switch clearHistoryHandler?() ?? .success(()) {
        case .success:
            historyRecords = []
            historyMetrics = []
            selectedHistoryID = nil
            insights = .empty
            showStatus("History cleared")
        case let .failure(error):
            showStatus(error.localizedDescription, isError: true)
        }
    }

    // MARK: Dictionary helpers

    var dictionaryTerms: [String] {
        termsText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    /// Distinctive words heard in recent dictations that the dictionary does
    /// not know yet, most frequent first.
    var dictionarySuggestions: [String] {
        let known = Set(dictionaryTerms.map { $0.lowercased() })
        var counts: [String: Int] = [:]
        for record in historyRecords.prefix(200) {
            for word in Self.distinctiveWords(in: record.finalText)
            where !known.contains(word.lowercased()) {
                counts[word, default: 0] += 1
            }
        }
        return counts
            .sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .prefix(6)
            .map(\.key)
    }

    func unknownWords(in record: DictationRecord) -> [String] {
        let known = Set(dictionaryTerms.map { $0.lowercased() })
        var seen = Set<String>()
        return Self.distinctiveWords(in: record.finalText).filter {
            !known.contains($0.lowercased()) && seen.insert($0.lowercased()).inserted
        }
    }

    func addDictionaryTerms(_ words: [String], save: Bool) {
        let known = Set(dictionaryTerms.map { $0.lowercased() })
        let additions = words.filter { !known.contains($0.lowercased()) }
        guard !additions.isEmpty else {
            return
        }
        termsText = (dictionaryTerms + additions).joined(separator: "\n")
        if save {
            saveDictionary()
        }
    }

    func removeDictionaryTerm(_ word: String) {
        termsText = dictionaryTerms
            .filter { $0 != word }
            .joined(separator: "\n")
    }

    nonisolated static func distinctiveWords(in text: String) -> [String] {
        let separators = CharacterSet.alphanumerics
            .union(CharacterSet(charactersIn: "-+."))
            .inverted
        return text.components(separatedBy: separators).compactMap { raw in
            let token = raw.trimmingCharacters(in: CharacterSet(charactersIn: ".-+"))
            guard token.count >= 3 else {
                return nil
            }
            let letters = token.filter(\.isLetter)
            guard !letters.isEmpty else {
                return nil
            }
            let uppercase = letters.filter(\.isUppercase).count
            let innerUppercase = token.dropFirst().contains { $0.isUppercase }
            let hasDigit = token.contains { $0.isNumber }
            // Acronyms (SEO), camelCase (HotkeyController) and names with
            // digits (GPT5) are worth teaching; plain capitalised words are not.
            let isAcronym = uppercase >= 2 && letters.count <= 8 && uppercase == letters.count
            return isAcronym || innerUppercase || (hasDigit && uppercase > 0) ? token : nil
        }
    }

    // MARK: Recording bar

    func setRecordingBarCompact(_ compact: Bool) {
        recordingBarIsCompact = compact
        if let recordingBarStyleHandler {
            recordingBarStyleHandler(compact)
        } else {
            UserDefaults.standard.set(compact, forKey: "floatingBarIsCompact")
        }
        showStatus(compact ? "Recording bar set to bubble" : "Recording bar set to flow bar")
    }

    var diagnosticIssueCount: Int {
        guard let info = diagnosticInfo else {
            return 0
        }
        return [
            info.accessibilityStatus == "Granted",
            info.inputMonitoringStatus == "Granted",
            info.hotkeyStatus.contains("Active")
        ].filter { !$0 }.count
    }

    func copyLastTranscript() {
        guard let record = historyRecords.first else {
            showStatus("No dictation yet", isError: true)
            return
        }
        copy(record)
    }

    func copy(_ record: DictationRecord) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(record.finalText, forType: .string)
        showStatus("Copied to clipboard")
    }

    func refresh() {
        refreshHandler?()
    }

    func retryHotkeys() {
        retryHotkeysHandler?()
        showStatus("Hotkeys restarted")
    }

    func requestAccessibility() {
        requestAccessibilityHandler?()
        showStatus("Accessibility request opened")
    }

    func requestInputMonitoring() {
        requestInputMonitoringHandler?()
        showStatus("Input Monitoring request opened")
    }

    func installAvailableUpdate() {
        guard let update = updatePresentation.update else {
            return
        }
        updatePresentation = .installing(update)
        installUpdateHandler?(update)
    }

    func showStatus(_ message: String, isError: Bool = false) {
        statusTask?.cancel()
        statusMessage = message
        statusIsError = isError

        statusTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else {
                return
            }
            self?.statusMessage = ""
        }
    }

    private func parsedDictionary() throws -> PersonalDictionary {
        let terms = termsText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var replacements: [String: String] = [:]
        for rawLine in replacementsText.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else {
                continue
            }
            guard let separator = line.range(of: "=") else {
                throw DictionaryEditorError.invalidReplacement(line)
            }

            let source = String(line[..<separator.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            let target = String(line[separator.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !source.isEmpty, !target.isEmpty else {
                throw DictionaryEditorError.invalidReplacement(line)
            }
            replacements[source] = target
        }

        return PersonalDictionary(terms: terms, replacements: replacements)
    }
}

@MainActor
final class SettingsWindowController: NSWindowController {
    var onSaveSettings: ((AppConfiguration) -> Result<Void, Error>)?
    var onChangeOutputMode: ((DictationOutputMode) -> Result<Void, Error>)?
    var onSaveDictionary: ((PersonalDictionary) -> Result<Void, Error>)?
    var onClearHistory: (() -> Result<Void, Error>)?
    var onRefresh: (() -> Void)?
    var onRequestAccessibility: (() -> Void)?
    var onRequestInputMonitoring: (() -> Void)?
    var onOpenSupportFolder: (() -> Void)?
    var onOpenDiagnosticLog: (() -> Void)?
    var onRetryHotkeys: (() -> Void)?
    var onInstallUpdate: ((LocalFlowAvailableUpdate) -> Void)?
    var onSetRecordingBarCompact: ((Bool) -> Void)?
    var onWindowClosed: (() -> Void)?

    private let model: LocalFlowHubModel

    init() {
        let model = LocalFlowHubModel()
        self.model = model

        let hostingController = NSHostingController(rootView: LocalFlowHubView(model: model))
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1120, height: 760),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.contentViewController = hostingController
        window.title = "LocalFlow"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = .windowBackgroundColor
        window.minSize = NSSize(width: 940, height: 640)
        window.animationBehavior = .documentWindow
        window.setFrameAutosaveName("LocalFlowHubWindow")
        window.center()

        super.init(window: window)
        window.delegate = self
        configureModelActions()
        configureAppActivityObservers()
    }

    required init?(coder: NSCoder) {
        nil
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func update(
        configuration: AppConfiguration,
        dictionary: PersonalDictionary,
        historyRecords: [DictationRecord],
        historyMetrics: [DictationMetric],
        envSource: URL?,
        dictionarySource: URL?,
        historyURL: URL,
        appSupportURL: URL,
        diagnosticInfo: LocalFlowDiagnosticInfo
    ) {
        model.update(
            configuration: configuration,
            dictionary: dictionary,
            historyRecords: historyRecords,
            historyMetrics: historyMetrics,
            diagnosticInfo: diagnosticInfo
        )
    }

    func selectHistoryTab() {
        model.selectedSection = .history
    }

    func insertHistoryRecord(_ record: DictationRecord) {
        model.insertHistoryRecord(record)
    }

    func showHistoryLoadError(_ message: String?) {
        model.showStatus(message ?? "History loaded", isError: message != nil)
    }

    func showInsertionOutcome(_ outcome: TextInsertionOutcome) {
        model.showInsertionOutcome(outcome)
    }

    func updateOutputMode(_ mode: DictationOutputMode) {
        model.configuration.outputMode = mode
    }

    func selectHomeTab() {
        model.selectedSection = .home
    }

    func selectSettingsTab(message: String? = nil) {
        model.selectedSection = .settings
        if let message {
            model.showStatus(message, isError: true)
        }
    }

    func updateUpdatePresentation(_ presentation: LocalFlowUpdatePresentation) {
        model.updatePresentation = presentation
    }

    private func configureModelActions() {
        model.saveSettingsHandler = { [weak self] configuration in
            self?.onSaveSettings?(configuration) ?? .success(())
        }
        model.outputModeChangeHandler = { [weak self] mode in
            self?.onChangeOutputMode?(mode) ?? .success(())
        }
        model.saveDictionaryHandler = { [weak self] dictionary in
            self?.onSaveDictionary?(dictionary) ?? .success(())
        }
        model.clearHistoryHandler = { [weak self] in
            self?.onClearHistory?() ?? .success(())
        }
        model.refreshHandler = { [weak self] in
            self?.onRefresh?()
        }
        model.requestAccessibilityHandler = { [weak self] in
            self?.onRequestAccessibility?()
        }
        model.requestInputMonitoringHandler = { [weak self] in
            self?.onRequestInputMonitoring?()
        }
        model.openSupportFolderHandler = { [weak self] in
            self?.onOpenSupportFolder?()
        }
        model.openDiagnosticLogHandler = { [weak self] in
            self?.onOpenDiagnosticLog?()
        }
        model.retryHotkeysHandler = { [weak self] in
            self?.onRetryHotkeys?()
        }
        model.installUpdateHandler = { [weak self] update in
            self?.onInstallUpdate?(update)
        }
        model.recordingBarStyleHandler = { [weak self] compact in
            self?.onSetRecordingBarCompact?(compact)
        }
    }

    private func configureAppActivityObservers() {
        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(applicationActivityDidChange(_:)),
            name: NSApplication.didBecomeActiveNotification,
            object: NSApp
        )
        center.addObserver(
            self,
            selector: #selector(applicationActivityDidChange(_:)),
            name: NSApplication.didResignActiveNotification,
            object: NSApp
        )
    }

    @objc nonisolated
    private func applicationActivityDidChange(_ notification: Notification) {
        AppKitMainThreadBridge.run {
            refreshHubAnimationActivity()
        }
    }

    private func refreshHubAnimationActivity() {
        model.isHubAnimationActive = NSApp.isActive
            && window?.isVisible == true
            && window?.isMiniaturized == false
            && window?.isKeyWindow == true
    }
}

extension SettingsWindowController: NSWindowDelegate {
    nonisolated func windowDidBecomeKey(_ notification: Notification) {
        AppKitMainThreadBridge.run {
            refreshHubAnimationActivity()
        }
    }

    nonisolated func windowDidResignKey(_ notification: Notification) {
        AppKitMainThreadBridge.run {
            refreshHubAnimationActivity()
        }
    }

    nonisolated func windowDidMiniaturize(_ notification: Notification) {
        AppKitMainThreadBridge.run {
            model.isHubAnimationActive = false
        }
    }

    nonisolated func windowDidDeminiaturize(_ notification: Notification) {
        AppKitMainThreadBridge.run {
            refreshHubAnimationActivity()
        }
    }

    nonisolated func windowWillClose(_ notification: Notification) {
        AppKitMainThreadBridge.run {
            model.isHubAnimationActive = false
            onWindowClosed?()
        }
    }
}

private enum DictionaryEditorError: LocalizedError {
    case invalidReplacement(String)

    var errorDescription: String? {
        switch self {
        case let .invalidReplacement(line):
            return "Invalid replacement: \(line)"
        }
    }
}
