import LocalFlowCore
import SwiftUI

// MARK: - Dictionary

struct LocalFlowDictionaryView: View {
    @ObservedObject var model: LocalFlowHubModel
    @State private var tab: Tab = .vocabulary
    @State private var newTerm = ""
    @State private var newSpoken = ""
    @State private var newWritten = ""
    @State private var editsAsText = false
    @State private var tryInput = "on teste local flow avec le dictionnaire"

    enum Tab: String, CaseIterable, Identifiable {
        case vocabulary = "Vocabulary"
        case replacements = "Replacements"

        var id: String { rawValue }
    }

    private struct Replacement: Identifiable {
        var id: String { spoken }
        var spoken: String
        var written: String
    }

    private var replacements: [Replacement] {
        model.replacementsText
            .components(separatedBy: .newlines)
            .compactMap { line -> Replacement? in
                guard let separator = line.range(of: "=") else {
                    return nil
                }
                let spoken = String(line[..<separator.lowerBound]).trimmingCharacters(in: .whitespaces)
                let written = String(line[separator.upperBound...]).trimmingCharacters(in: .whitespaces)
                guard !spoken.isEmpty, !written.isEmpty else {
                    return nil
                }
                return Replacement(spoken: spoken, written: written)
            }
    }

    private var tryOutput: String {
        var map: [String: String] = [:]
        for replacement in replacements {
            map[replacement.spoken] = replacement.written
        }
        var output = ReplacementEngine.apply(map, to: tryInput)
        // Vocabulary words are matched case-insensitively and re-cased.
        for term in model.dictionaryTerms {
            output = output.replacingOccurrences(
                of: term,
                with: term,
                options: [.caseInsensitive]
            )
        }
        return output
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HubPageHeader(
                    eyebrow: "Teach LocalFlow your language",
                    title: "Dictionary",
                    subtitle: "Names, products and jargon LocalFlow should always spell right, plus spoken shortcuts"
                ) {
                    HStack(spacing: 8) {
                        Button {
                            model.refresh()
                        } label: {
                            Label("Reload", systemImage: "arrow.clockwise")
                        }
                        .buttonStyle(HubSecondaryButtonStyle())

                        Button {
                            model.saveDictionary()
                        } label: {
                            Label("Save", systemImage: "checkmark")
                        }
                        .buttonStyle(HubPrimaryButtonStyle())
                    }
                }

                if !model.dictionarySuggestions.isEmpty {
                    suggestionBanner
                }

                HStack(alignment: .top, spacing: 14) {
                    HubCard(padding: 18) {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                HubSegmentedControl(
                                    options: Tab.allCases,
                                    selection: $tab,
                                    title: \.rawValue
                                )
                                Spacer()
                                Text(tab == .vocabulary ? "\(model.dictionaryTerms.count) words" : "\(replacements.count) rules")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }

                            switch tab {
                            case .vocabulary:
                                vocabulary
                            case .replacements:
                                replacementTable
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 14) {
                        tryItCard
                        focusCard
                    }
                    .frame(width: 300)
                }
            }
            .padding(.horizontal, 30)
            .padding(.top, 28)
            .padding(.bottom, 30)
        }
    }

    // MARK: Suggestions

    private var suggestionBanner: some View {
        HubCard(padding: 16) {
            HStack(alignment: .center, spacing: 14) {
                GlassOrbView(
                    theme: OrbEvolution.progression(
                        forWords: model.insights.totalWords,
                        overrideID: model.configuration.orbThemeOverride
                    ).theme,
                    diameter: 40,
                    isAnimating: false
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text("LocalFlow heard \(model.dictionarySuggestions.count) words it doesn't know yet")
                        .font(.system(size: 12, weight: .semibold))
                    Text("Picked up from your History. Add them so they're spelled right next time.")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 10)

                HStack(spacing: 6) {
                    ForEach(model.dictionarySuggestions, id: \.self) { word in
                        Button {
                            model.addDictionaryTerms([word], save: true)
                        } label: {
                            Text("+ \(word)")
                                .font(.system(size: 11, weight: .medium))
                                .padding(.horizontal, 10)
                                .frame(height: 26)
                                .background(Capsule().fill(Color.white.opacity(0.07)))
                                .overlay {
                                    Capsule().stroke(Color.white.opacity(0.16), style: StrokeStyle(lineWidth: 0.75, dash: [3, 2]))
                                }
                        }
                        .buttonStyle(.plain)
                        .help("Add \(word) to the vocabulary")
                    }
                }
            }
        }
    }

    // MARK: Vocabulary

    @ViewBuilder
    private var vocabulary: some View {
        HStack(spacing: 8) {
            TextField("Add a name, product or acronym…", text: $newTerm)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .padding(.horizontal, 12)
                .frame(height: 34)
                .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(HubPalette.border, lineWidth: 0.75)
                }
                .onSubmit(addNewTerm)
            Button("Add", action: addNewTerm)
                .buttonStyle(HubPrimaryButtonStyle())
                .disabled(newTerm.trimmingCharacters(in: .whitespaces).isEmpty)
        }

        if editsAsText {
            TextEditor(text: $model.termsText)
                .font(.system(size: 12, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(8)
                .frame(minHeight: 220)
                .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        } else if model.dictionaryTerms.isEmpty {
            HubEmptyState(
                symbol: "character.book.closed",
                title: "No words yet",
                message: "Add names, products and acronyms you say often."
            )
            .frame(maxWidth: .infinity)
        } else {
            HubFlowLayout(spacing: 6) {
                ForEach(model.dictionaryTerms, id: \.self) { term in
                    HStack(spacing: 4) {
                        Text(term)
                            .font(.system(size: 12, weight: .medium))
                        Button {
                            model.removeDictionaryTerm(term)
                            model.saveDictionary()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(.secondary)
                                .frame(width: 16, height: 16)
                        }
                        .buttonStyle(.plain)
                        .help("Remove \(term)")
                    }
                    .padding(.leading, 11)
                    .padding(.trailing, 5)
                    .frame(height: 28)
                    .background(Capsule().fill(Color.white.opacity(0.06)))
                    .overlay { Capsule().stroke(HubPalette.border, lineWidth: 0.75) }
                }
            }
        }

        Button(editsAsText ? "Show as chips" : "Edit as text") {
            editsAsText.toggle()
        }
        .buttonStyle(.plain)
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(.secondary)
    }

    private func addNewTerm() {
        let words = newTerm
            .components(separatedBy: CharacterSet(charactersIn: ",\n"))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !words.isEmpty else {
            return
        }
        model.addDictionaryTerms(words, save: true)
        newTerm = ""
    }

    // MARK: Replacements

    @ViewBuilder
    private var replacementTable: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text("WHEN YOU SAY").frame(maxWidth: .infinity, alignment: .leading)
                Text("").frame(width: 16)
                Text("LOCALFLOW WRITES").frame(maxWidth: .infinity, alignment: .leading)
                Text("").frame(width: 24)
            }
            .font(.system(size: 9.5, weight: .semibold))
            .tracking(0.9)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 4)
            .padding(.bottom, 8)

            ForEach(replacements) { replacement in
                HStack(spacing: 12) {
                    Text("“\(replacement.spoken)”")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                        .frame(width: 16)
                    Text(replacement.written)
                        .font(.system(size: 12, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        removeReplacement(replacement)
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.plain)
                    .help("Remove this rule")
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 9)
                .overlay(alignment: .top) {
                    Rectangle().fill(HubPalette.border).frame(height: 1)
                }
            }

            HStack(spacing: 8) {
                TextField("spoken phrase", text: $newSpoken)
                    .textFieldStyle(.roundedBorder)
                Image(systemName: "arrow.right")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                TextField("final text", text: $newWritten)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addReplacement)
                Button("Add", action: addReplacement)
                    .buttonStyle(HubSecondaryButtonStyle())
                    .disabled(newSpoken.trimmingCharacters(in: .whitespaces).isEmpty || newWritten.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.top, 12)
        }
    }

    private func addReplacement() {
        let spoken = newSpoken.trimmingCharacters(in: .whitespaces)
        let written = newWritten.trimmingCharacters(in: .whitespaces)
        guard !spoken.isEmpty, !written.isEmpty else {
            return
        }
        let current = model.replacementsText.trimmingCharacters(in: .whitespacesAndNewlines)
        let line = "\(spoken) = \(written)"
        model.replacementsText = current.isEmpty ? line : current + "\n" + line
        model.saveDictionary()
        newSpoken = ""
        newWritten = ""
    }

    private func removeReplacement(_ replacement: Replacement) {
        model.replacementsText = model.replacementsText
            .components(separatedBy: .newlines)
            .filter { line in
                guard let separator = line.range(of: "=") else {
                    return true
                }
                return String(line[..<separator.lowerBound]).trimmingCharacters(in: .whitespaces) != replacement.spoken
            }
            .joined(separator: "\n")
        model.saveDictionary()
    }

    // MARK: Side cards

    private var tryItCard: some View {
        HubCard(padding: 18) {
            VStack(alignment: .leading, spacing: 10) {
                HubCardTitle(symbol: "text.cursor", title: "Try it")
                Text("Type a sentence the way you would say it.")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                TextField("Type a sentence…", text: $tryInput, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .lineLimit(2...4)
                    .padding(10)
                    .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                Image(systemName: "arrow.down")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
                Text(tryOutput.isEmpty ? " " : tryOutput)
                    .font(.system(size: 12))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(Color.white.opacity(0.16), lineWidth: 0.75)
                    }
            }
        }
    }

    private var focusCard: some View {
        let count = model.dictionaryTerms.count
        return HubCard(padding: 18) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(count <= 100 ? HubPalette.healthy : HubPalette.warning)
                        .frame(width: 7, height: 7)
                    Text(count <= 100 ? "Focused list" : "Long list")
                        .font(.system(size: 12, weight: .semibold))
                }
                HubBar(
                    fraction: CGFloat(min(count, 100)) / 100,
                    color: count <= 100 ? HubPalette.healthy : HubPalette.warning
                )
                Text("\(count) of ~100 recommended. A short list of rare words helps recognition more than a long one.")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Lays out chips left to right and wraps them onto new lines.
struct HubFlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: min(widest, maxWidth), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Settings

struct LocalFlowSettingsView: View {
    @ObservedObject var model: LocalFlowHubModel
    @State private var section: SettingsSection = .modes

    private static let previewLevels: [CGFloat] = [6, 10, 5, 14, 9, 12, 4, 13, 8, 15, 6, 11, 7, 5]

    enum SettingsSection: String, CaseIterable, Identifiable {
        case modes = "Writing modes"
        case shortcuts = "Shortcuts & voice"
        case interface = "Interface & orb"
        case engine = "Transcription engine"
        case privacy = "Privacy & data"

        var id: String { rawValue }

        var symbol: String {
            switch self {
            case .modes:
                return "text.quote"
            case .shortcuts:
                return "keyboard"
            case .interface:
                return "circle.hexagongrid"
            case .engine:
                return "waveform"
            case .privacy:
                return "lock"
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HubPageHeader(
                eyebrow: "Make it yours",
                title: "Settings",
                subtitle: "Stored on this Mac in LocalFlow's application data"
            ) {
                Button {
                    model.saveSettings()
                } label: {
                    Label("Save settings", systemImage: "checkmark")
                }
                .buttonStyle(HubPrimaryButtonStyle())
            }

            HStack(alignment: .top, spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(SettingsSection.allCases) { item in
                        Button {
                            section = item
                        } label: {
                            HStack(spacing: 9) {
                                Image(systemName: item.symbol)
                                    .font(.system(size: 11, weight: .medium))
                                    .frame(width: 16)
                                Text(item.rawValue)
                                    .font(.system(size: 12, weight: section == item ? .medium : .regular))
                                Spacer()
                            }
                            .foregroundStyle(section == item ? .white : .white.opacity(0.62))
                            .padding(.horizontal, 10)
                            .frame(height: 32)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(section == item ? Color.white.opacity(0.08) : .clear)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(width: 190)

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        switch section {
                        case .modes:
                            modesSection
                        case .shortcuts:
                            shortcutsSection
                        case .interface:
                            interfaceSection
                        case .engine:
                            engineSection
                        case .privacy:
                            privacySection
                        }
                    }
                    .padding(.bottom, 30)
                }
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 28)
    }

    // MARK: Sections

    @ViewBuilder
    private var modesSection: some View {
        HStack(spacing: 10) {
            modeCard(.transcript, title: "Raw", text: "Exactly what you said, punctuated and cleaned of hesitations. Nothing is rewritten.")
            modeCard(.prompt, title: "Prompt", text: "Rambling notes become the clear, actionable prompt a coding agent or chatbot wants.")
            modeCard(.email, title: "Mail", text: "A complete email in your own voice. Say “formel” or “chill” to set the tone.")
        }

        HubSettingsSection(
            symbol: "sparkles",
            title: "Writing model",
            subtitle: "Used by Prompt and Mail."
        ) {
            HubSettingRow(
                label: "AI writing model",
                help: "GPT-5.6 Luna runs with reasoning disabled for low latency and strong writing quality."
            ) {
                TextField("gpt-5.6-luna", text: $model.configuration.promptModel)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 240)
            }
        }

        HubSettingsSection(
            symbol: "app.badge",
            title: "App-aware writing",
            subtitle: "LocalFlow adapts its hints to the app in front of you."
        ) {
            HubSettingRow(label: "Terminal & Codex", help: "Commands and technical names are kept exact.") {
                HubTag(text: "Prompt hints")
            }
            HubSettingRow(label: "Cursor", help: "Code identifiers keep their casing.") {
                HubTag(text: "Prompt hints")
            }
            HubSettingRow(label: "WhatsApp & Telegram", help: "Short, natural messages without formal structure.") {
                HubTag(text: "Chat hints")
            }
        }
    }

    private func modeCard(_ mode: DictationOutputMode, title: String, text: String) -> some View {
        let isSelected = model.configuration.outputMode == mode
        return Button {
            model.configuration.outputMode = mode
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(HubModeTint.color(for: mode))
                        .frame(width: 8, height: 8)
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    if isSelected {
                        Text("DEFAULT")
                            .font(.system(size: 9, weight: .semibold))
                            .tracking(0.8)
                            .foregroundStyle(.secondary)
                    }
                }
                Text(text)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [HubPalette.cardTop, HubPalette.cardBottom],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.3) : HubPalette.border, lineWidth: isSelected ? 1 : 0.75)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var shortcutsSection: some View {
        HubSettingsSection(
            symbol: "keyboard",
            title: "Shortcuts",
            subtitle: "Global shortcuts work while LocalFlow runs in the background."
        ) {
            HubSettingRow(label: "Hold to talk", help: "Hold this key while speaking, then release.") {
                TextField("fn", text: $model.configuration.holdHotkey)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 170)
            }
            HubSettingRow(label: "Fallback hold", help: "Reliable alternative when Fn is unavailable.") {
                TextField("option+space", text: $model.configuration.fallbackHoldHotkey)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 170)
            }
            HubSettingRow(label: "Hands-free toggle", help: "Start or stop a locked recording.") {
                TextField("fn+space", text: $model.configuration.toggleHotkey)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 170)
            }
            HubSettingRow(label: "Cancel recording", help: "Discards the current recording without transcribing or pasting.") {
                HubKeycap("esc")
            }
        }

        HubSettingsSection(
            symbol: "mic",
            title: "Voice & audio",
            subtitle: "Keep Bluetooth playback clear while LocalFlow listens."
        ) {
            HubSettingRow(
                label: "Protect AirPods audio",
                help: "When a Bluetooth headset is the active microphone, LocalFlow uses the Mac microphone instead, so the headset never drops into low-quality call mode."
            ) {
                Toggle("", isOn: $model.configuration.preferBuiltInMicrophoneForBluetooth)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            HubSettingRow(
                label: "Double-clap control",
                help: "Two claps start or finish a hands-free dictation. LocalFlow listens with the Mac microphone while idle, so macOS shows its microphone indicator."
            ) {
                Toggle("", isOn: $model.configuration.enableDoubleClapControl)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
        }
    }

    @ViewBuilder
    private var interfaceSection: some View {
        let progression = OrbEvolution.progression(
            forWords: model.insights.totalWords,
            overrideID: model.configuration.orbThemeOverride
        )

        HubCard(padding: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    HubCardTitle(symbol: "rectangle.bottomthird.inset.filled", title: "Recording bar")
                    Spacer()
                    Text("Shown while you hold fn")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                .padding(16)

                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: [Color(white: 0.14), Color(white: 0.06)],
                                center: .top,
                                startRadius: 0,
                                endRadius: 260
                            )
                        )
                    HStack(spacing: 12) {
                        GlassOrbView(theme: progression.theme, diameter: 34, isAnimating: model.isHubAnimationActive)
                        HStack(spacing: 3) {
                            ForEach(Array(Self.previewLevels.enumerated()), id: \.offset) { _, level in
                                Capsule()
                                    .fill(Color.white.opacity(0.85))
                                    .frame(width: 2.5, height: level)
                            }
                        }
                        Text("0:07")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.8))
                        Text(model.configuration.outputMode.compactDisplayName)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(HubModeTint.color(for: model.configuration.outputMode))
                            .padding(.horizontal, 8)
                            .frame(height: 20)
                            .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                    .padding(.leading, 6)
                    .padding(.trailing, 14)
                    .frame(height: 44)
                    .background(Capsule().fill(Color.black.opacity(0.85)))
                    .overlay { Capsule().stroke(Color.white.opacity(0.1), lineWidth: 0.75) }
                    .shadow(color: progression.theme.secondary.color.opacity(0.35), radius: 18)
                }
                .frame(height: 120)
                .padding([.horizontal, .bottom], 14)
            }
        }

        HubSettingsSection(
            symbol: "circle.hexagongrid",
            title: "Orb Lab",
            subtitle: "Your orb changes material as your word count grows. Turn off automatic progression to try any material."
        ) {
            HubOrbThemePicker(selection: $model.configuration.orbThemeOverride)
        }
    }

    @ViewBuilder
    private var engineSection: some View {
        HubSettingsSection(
            symbol: "waveform",
            title: "OpenAI & transcription",
            subtitle: "Your API key stays in LocalFlow's local application data."
        ) {
            HubSettingRow(label: "API key", help: "Used for transcription, Prompt and Mail.") {
                SecureField("sk-…", text: $model.apiKey)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 320)
            }
            HubSettingRow(label: "Transcription model", help: "OpenAI audio transcription model.") {
                TextField(AppConfiguration.defaultTranscriptionModel, text: $model.configuration.transcriptionModel)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 240)
            }
            HubSettingRow(label: "Language", help: "ISO language hint sent with each recording.") {
                TextField("fr", text: $model.configuration.transcriptionLanguage)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 110)
            }
        }
    }

    @ViewBuilder
    private var privacySection: some View {
        HubSettingsSection(
            symbol: "lock",
            title: "Local data & clipboard",
            subtitle: "Control what LocalFlow keeps and how it restores your clipboard."
        ) {
            HubSettingRow(
                label: "History retention",
                help: "Days transcripts stay in local history. 0 keeps them forever. Word counts for your orb are kept without the text."
            ) {
                HStack(spacing: 7) {
                    TextField("0", value: $model.configuration.historyRetentionDays, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 76)
                    Text(model.configuration.historyRetentionDays == 0 ? "forever" : "days")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
            HubSettingRow(label: "Restore clipboard", help: "Return your previous clipboard content after text is pasted.") {
                Toggle("", isOn: $model.configuration.restoreClipboardAfterPaste)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            if model.configuration.restoreClipboardAfterPaste {
                HubSettingRow(label: "Restore delay", help: "Wait before restoring the previous clipboard.") {
                    HStack(spacing: 7) {
                        TextField("900", value: $model.configuration.pasteRestoreDelayMilliseconds, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 76)
                        Text("ms")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            HubSettingRow(label: "Audio recordings", help: "Deleted from disk as soon as the text comes back.") {
                HubTag(text: "Never kept")
            }
        }
    }
}

struct HubTag: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 9)
            .frame(height: 22)
            .background(Capsule().fill(Color.white.opacity(0.06)))
            .overlay { Capsule().stroke(HubPalette.border, lineWidth: 0.75) }
    }
}

private struct HubOrbThemePicker: View {
    @Binding var selection: String

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: 8),
        count: 5
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Automatic progression")
                        .font(.system(size: 12, weight: .semibold))
                    Text("Unlock materials naturally as your word count grows.")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle(
                    "",
                    isOn: Binding(
                        get: { selection == "automatic" },
                        set: { isOn in
                            withAnimation(.easeOut(duration: 0.2)) {
                                selection = isOn ? "automatic" : OrbEvolution.brandTheme.id
                            }
                        }
                    )
                )
                .toggleStyle(.switch)
                .labelsHidden()
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(OrbEvolution.themes) { theme in
                    orbButton(theme)
                }
            }

            Text(
                selection == "automatic"
                    ? "Pick any orb to override automatic progression. Save settings to apply it to the recording bar."
                    : "Override on: the chosen orb is used everywhere. Your word count still grows in the background."
            )
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
        }
        .padding(16)
    }

    private func orbButton(_ theme: OrbTheme) -> some View {
        let isSelected = selection == theme.id

        return Button {
            withAnimation(.easeOut(duration: 0.2)) {
                selection = theme.id
            }
        } label: {
            VStack(spacing: 6) {
                GlassOrbView(theme: theme, diameter: 46, isAnimating: false)
                Text(theme.name)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(theme.material.tagline)
                    .font(.system(size: 8.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Color.white.opacity(0.08) : Color.black.opacity(0.22))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.3) : HubPalette.border, lineWidth: isSelected ? 1 : 0.75)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(theme.material.tagline)
        .accessibilityLabel("\(theme.name), \(theme.material.tagline)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

private struct HubSettingsSection<Content: View>: View {
    let symbol: String
    let title: String
    let subtitle: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        HubCard(padding: 0) {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 10) {
                    HubCardTitle(symbol: symbol, title: title)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 4)

                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.leading, 33)
                    .padding(.bottom, 10)

                Divider().opacity(0.6)

                VStack(spacing: 0) {
                    content()
                }
            }
        }
    }
}

private struct HubSettingRow<Control: View>: View {
    let label: String
    let help: String
    @ViewBuilder let control: () -> Control

    var body: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                Text(help)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: 400, alignment: .leading)

            Spacer()
            control()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) {
            Divider()
                .opacity(0.5)
                .padding(.leading, 16)
        }
    }
}

// MARK: - Diagnostics

struct LocalFlowDiagnosticsView: View {
    @ObservedObject var model: LocalFlowHubModel
    @State private var logLines: [String] = []

    private func loadLog(from path: String) {
        guard let text = try? String(contentsOfFile: path, encoding: .utf8) else {
            logLines = []
            return
        }
        logLines = text
            .split(separator: "\n", omittingEmptySubsequences: true)
            .suffix(12)
            .map(String.init)
    }

    private struct Check: Identifiable {
        var id: String { title }
        var title: String
        var detail: String
        var isHealthy: Bool
        var fixTitle: String
        var fix: () -> Void
    }

    private func checks(for info: LocalFlowDiagnosticInfo) -> [Check] {
        [
            Check(
                title: "Accessibility",
                detail: info.accessibilityStatus == "Granted"
                    ? "Allowed · LocalFlow can paste into any app"
                    : info.accessibilityStatus,
                isHealthy: info.accessibilityStatus == "Granted",
                fixTitle: "Allow",
                fix: { model.requestAccessibility() }
            ),
            Check(
                title: "Input Monitoring",
                detail: info.inputMonitoringStatus == "Granted"
                    ? "Allowed · global shortcuts can listen"
                    : info.inputMonitoringStatus,
                isHealthy: info.inputMonitoringStatus == "Granted",
                fixTitle: "Allow",
                fix: { model.requestInputMonitoring() }
            ),
            Check(
                title: "Hotkeys",
                detail: info.hotkeyStatus,
                isHealthy: info.hotkeyStatus.contains("Active"),
                fixTitle: "Restart hotkeys",
                fix: { model.retryHotkeys() }
            )
        ]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HubPageHeader(
                    eyebrow: "Health & permissions",
                    title: "Diagnostics",
                    subtitle: "Everything LocalFlow needs to hear you, write, and paste"
                ) {
                    Button {
                        model.refresh()
                    } label: {
                        Label("Run check", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(HubPrimaryButtonStyle())
                }

                if let info = model.diagnosticInfo {
                    let allChecks = checks(for: info)
                    let issues = allChecks.filter { !$0.isHealthy }

                    HubCard(padding: 20) {
                        HStack(spacing: 20) {
                            GlassOrbView(
                                theme: OrbEvolution.themes.first {
                                    $0.material == (issues.isEmpty ? .aurora : .lava)
                                } ?? OrbEvolution.brandTheme,
                                diameter: 84,
                                isAnimating: model.isHubAnimationActive
                            )
                            VStack(alignment: .leading, spacing: 5) {
                                Text(
                                    issues.isEmpty
                                        ? "All systems clear"
                                        : "\(issues.count) thing\(issues.count == 1 ? "" : "s") to look at"
                                )
                                .font(.system(size: 20, weight: .medium))
                                .tracking(-0.4)
                                Text(
                                    issues.isEmpty
                                        ? "Recording, transcription and paste are ready. The orb glows calm when everything is fine."
                                        : "Fix the items below to keep dictation reliable. Each fix takes one click."
                                )
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                        }
                    }

                    HubCard(padding: 0) {
                        VStack(spacing: 0) {
                            ForEach(Array(allChecks.enumerated()), id: \.element.id) { index, check in
                                HStack(spacing: 14) {
                                    Image(systemName: check.isHealthy ? "checkmark" : "exclamationmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(check.isHealthy ? HubPalette.healthy : HubPalette.warning)
                                        .frame(width: 22, height: 22)
                                        .background(
                                            Circle().fill((check.isHealthy ? HubPalette.healthy : HubPalette.warning).opacity(0.14))
                                        )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(check.title)
                                            .font(.system(size: 12, weight: .medium))
                                        Text(check.detail)
                                            .font(.system(size: 10))
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    if check.isHealthy {
                                        Text("OK")
                                            .font(.system(size: 10, design: .monospaced))
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Button(check.fixTitle, action: check.fix)
                                            .buttonStyle(HubPrimaryButtonStyle())
                                    }
                                }
                                .padding(.horizontal, 18)
                                .padding(.vertical, 13)

                                if index < allChecks.count - 1 {
                                    Divider().opacity(0.5).padding(.leading, 54)
                                }
                            }
                        }
                    }

                    HStack(alignment: .top, spacing: 14) {
                        HubCard {
                            VStack(alignment: .leading, spacing: 12) {
                                HubCardTitle(symbol: "command", title: "Runtime")
                                HubDiagnosticLine(label: "Hotkey engine", value: info.hotkeyStatus)
                                HubDiagnosticLine(label: "Last hotkey", value: info.lastHotkey)
                                HubDiagnosticLine(label: "Fn / Globe", value: info.fnGlobeAction)
                                HStack(spacing: 8) {
                                    Button("Restart hotkeys") {
                                        model.retryHotkeys()
                                    }
                                    .buttonStyle(HubSecondaryButtonStyle())
                                    Button("Reload configuration") {
                                        model.refresh()
                                    }
                                    .buttonStyle(HubSecondaryButtonStyle())
                                }
                                .padding(.top, 4)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        HubCard {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    HubCardTitle(symbol: "folder", title: "Local files")
                                    Spacer()
                                    Button("Open folder") {
                                        model.openSupportFolderHandler?()
                                    }
                                    .buttonStyle(HubSecondaryButtonStyle())
                                    Button("Open log") {
                                        model.openDiagnosticLogHandler?()
                                    }
                                    .buttonStyle(HubSecondaryButtonStyle())
                                }
                                HubPathLine(label: "Configuration", value: info.envPath)
                                HubPathLine(label: "Dictionary", value: info.dictionaryPath)
                                HubPathLine(label: "History", value: info.historyPath)
                                HubPathLine(label: "Local data", value: info.localDataPath)
                                HubPathLine(label: "Log", value: info.logPath)
                                HubPathLine(label: "Application", value: info.appPath)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    HubCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                HubCardTitle(symbol: "list.bullet.rectangle", title: "Recent log")
                                Spacer()
                                Button {
                                    loadLog(from: info.logPath)
                                } label: {
                                    Image(systemName: "arrow.clockwise")
                                        .frame(width: 14, height: 14)
                                }
                                .buttonStyle(HubSecondaryButtonStyle())
                                .help("Reload log")
                            }
                            if logLines.isEmpty {
                                Text("No log entries yet.")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            } else {
                                VStack(alignment: .leading, spacing: 5) {
                                    ForEach(Array(logLines.enumerated()), id: \.offset) { _, line in
                                        Text(line)
                                            .font(.system(size: 10, design: .monospaced))
                                            .foregroundStyle(
                                                line.localizedCaseInsensitiveContains("error")
                                                    || line.localizedCaseInsensitiveContains("fail")
                                                    ? HubPalette.warning
                                                    : Color.primary.opacity(0.7)
                                            )
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                            .textSelection(.enabled)
                                    }
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                        }
                    }
                    .onAppear {
                        loadLog(from: info.logPath)
                    }
                } else {
                    HubEmptyState(
                        symbol: "waveform.path.ecg",
                        title: "Loading diagnostics",
                        message: "LocalFlow is collecting runtime information."
                    )
                    .frame(maxWidth: .infinity, minHeight: 320)
                }
            }
            .padding(.horizontal, 30)
            .padding(.top, 28)
            .padding(.bottom, 36)
        }
    }
}

private struct HubDiagnosticLine: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 96, alignment: .leading)
            Text(value)
                .font(.system(size: 10, design: .monospaced))
                .textSelection(.enabled)
            Spacer()
        }
    }
}

private struct HubPathLine: View {
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 14) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 84, alignment: .leading)
            Text(value)
                .font(.system(size: 9.5, design: .monospaced))
                .lineLimit(1)
                .truncationMode(.middle)
                .textSelection(.enabled)
            Spacer()
        }
        .padding(.vertical, 1)
    }
}
