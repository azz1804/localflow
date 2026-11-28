import Foundation

public struct OpenAIRetryPolicy: Sendable {
    public static let `default` = OpenAIRetryPolicy()

    public let maxAttempts: Int
    public let initialDelay: TimeInterval
    public let maximumDelay: TimeInterval

    public init(
        maxAttempts: Int = 3,
        initialDelay: TimeInterval = 1,
        maximumDelay: TimeInterval = 4
    ) {
        let safeMaximumDelay = maximumDelay.isFinite ? maximumDelay : 1
        let safeInitialDelay = initialDelay.isFinite ? initialDelay : 0.2

        self.maxAttempts = min(max(maxAttempts, 1), 5)
        self.maximumDelay = min(max(safeMaximumDelay, 0), 10)
        self.initialDelay = min(max(safeInitialDelay, 0), self.maximumDelay)
    }
}

/// Wall-clock budget for a single request attempt. Healthy transcriptions
/// finish in a few seconds, so a stalled connection is abandoned early and
/// retried on a fresh one instead of waiting for the idle timeout.
public struct OpenAIRequestTimeouts: Sendable {
    public static let `default` = OpenAIRequestTimeouts()

    public let transcriptionBase: TimeInterval
    public let transcriptionPerMegabyte: TimeInterval
    public let transcriptionMaximum: TimeInterval
    public let polish: TimeInterval
    public let promptMode: TimeInterval

    public init(
        transcriptionBase: TimeInterval = 20,
        transcriptionPerMegabyte: TimeInterval = 6,
        transcriptionMaximum: TimeInterval = 90,
        polish: TimeInterval = 45,
        promptMode: TimeInterval = 30
    ) {
        self.transcriptionBase = max(0.001, transcriptionBase)
        self.transcriptionPerMegabyte = max(0, transcriptionPerMegabyte)
        self.transcriptionMaximum = max(self.transcriptionBase, transcriptionMaximum)
        self.polish = max(0.001, polish)
        self.promptMode = max(0.001, promptMode)
    }

    public func transcription(uploadByteCount: Int64) -> TimeInterval {
        let megabytes = Double(max(0, uploadByteCount)) / 1_048_576
        return min(
            transcriptionMaximum,
            transcriptionBase + transcriptionPerMegabyte * megabytes
        )
    }
}

public enum OpenAIClientError: Error, LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidResponse
    case badStatus(Int, String)
    case emptyTranscription
    case emptyPolishResponse
    case emptyPromptResponse
    case audioFileUnavailable
    case audioFileEmpty
    case audioFileTooLarge(actualBytes: Int64, maximumBytes: Int64)

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "OPENAI_API_KEY is missing. Add it to .env."
        case .invalidURL:
            return "The OpenAI API URL could not be created."
        case .invalidResponse:
            return "OpenAI returned an invalid response."
        case let .badStatus(statusCode, body):
            return "OpenAI request failed (HTTP \(statusCode)): \(Self.apiMessage(from: body))"
        case .emptyTranscription:
            return "OpenAI returned an empty transcription."
        case .emptyPolishResponse:
            return "OpenAI returned an empty polish response."
        case .emptyPromptResponse:
            return "OpenAI returned an empty Prompt Mode response."
        case .audioFileUnavailable:
            return "The audio recording is no longer available."
        case .audioFileEmpty:
            return "The audio recording is empty."
        case let .audioFileTooLarge(actualBytes, maximumBytes):
            return "The audio recording is too large to upload (\(actualBytes) bytes; maximum \(maximumBytes) bytes)."
        }
    }

    private static func apiMessage(from body: String) -> String {
        struct ErrorEnvelope: Decodable {
            struct APIError: Decodable {
                var message: String
            }
            var error: APIError
        }

        if let data = body.data(using: .utf8),
           let message = try? JSONDecoder().decode(
                ErrorEnvelope.self,
                from: data
           ).error.message.trimmingCharacters(
                in: .whitespacesAndNewlines
           ),
           !message.isEmpty {
            return message
        }
        let normalized = body.trimmingCharacters(in: .whitespacesAndNewlines)
        return normalized.isEmpty ? "No error details were returned." : normalized
    }
}

public final class OpenAIClient: @unchecked Sendable {
    private typealias Sleeper = @Sendable (TimeInterval) async throws -> Void

    public typealias SessionFactory = @Sendable () -> URLSession

    private let apiKey: String
    private let sessionFactory: SessionFactory
    private let retryPolicy: OpenAIRetryPolicy
    private let timeouts: OpenAIRequestTimeouts
    private let diagnostics: (@Sendable (String) -> Void)?
    private let sleeper: Sleeper

    /// Every attempt runs on a brand-new ephemeral session. URLSession
    /// silently upgrades a host to HTTP/3 once a response advertises it and
    /// remembers that on disk for a day; QUIC uploads then stall on networks
    /// that mishandle bursts of UDP, while the same upload over HTTP/2 takes
    /// a few seconds. A session that has learned nothing always starts on TCP.
    public static let isolatedSessionFactory: SessionFactory = {
        URLSession(configuration: .ephemeral)
    }

    public init(
        apiKey: String,
        sessionFactory: @escaping SessionFactory = OpenAIClient.isolatedSessionFactory,
        retryPolicy: OpenAIRetryPolicy = .default,
        timeouts: OpenAIRequestTimeouts = .default,
        diagnostics: (@Sendable (String) -> Void)? = nil
    ) {
        self.apiKey = apiKey
        self.sessionFactory = sessionFactory
        self.retryPolicy = retryPolicy
        self.timeouts = timeouts
        self.diagnostics = diagnostics
        self.sleeper = { delay in
            guard delay > 0 else {
                return
            }

            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        }
    }

    init(
        apiKey: String,
        sessionFactory: @escaping SessionFactory,
        retryPolicy: OpenAIRetryPolicy,
        timeouts: OpenAIRequestTimeouts = .default,
        diagnostics: (@Sendable (String) -> Void)? = nil,
        sleeper: @escaping @Sendable (TimeInterval) async throws -> Void
    ) {
        self.apiKey = apiKey
        self.sessionFactory = sessionFactory
        self.retryPolicy = retryPolicy
        self.timeouts = timeouts
        self.diagnostics = diagnostics
        self.sleeper = sleeper
    }

    /// `gpt-transcribe` takes its vocabulary as `keywords[]` and its language
    /// as `languages[]`; the gpt-4o-* and whisper models only read `language`
    /// and a free-text `prompt`.
    public static func usesKeywordVocabulary(model: String) -> Bool {
        model.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .hasPrefix("gpt-transcribe")
    }

    /// One keyword with `<`, `>` or a line break makes OpenAI reject the whole
    /// request, and a long list of unrelated terms lowers accuracy.
    static let maximumKeywordCount = 100

    static func sanitizedKeywords(_ keywords: [String]) -> [String] {
        var seen: Set<String> = []
        var sanitized: [String] = []
        for keyword in keywords {
            let cleaned = keyword
                .replacingOccurrences(of: "<", with: " ")
                .replacingOccurrences(of: ">", with: " ")
                .components(separatedBy: .whitespacesAndNewlines)
                .filter { !$0.isEmpty }
                .joined(separator: " ")
            guard !cleaned.isEmpty,
                  seen.insert(cleaned.lowercased()).inserted else {
                continue
            }
            sanitized.append(cleaned)
            if sanitized.count == maximumKeywordCount {
                break
            }
        }
        return sanitized
    }

    static func transcriptionFormFields(
        model: String,
        language: String,
        prompt: String,
        keywords: [String]
    ) -> [(name: String, value: String)] {
        var fields: [(name: String, value: String)] = [("model", model)]
        let language = language.trimmingCharacters(in: .whitespacesAndNewlines)

        if usesKeywordVocabulary(model: model) {
            // Sending both `language` and `languages[]` is a 400.
            if !language.isEmpty {
                fields.append(("languages[]", language))
            }
            for keyword in sanitizedKeywords(keywords) {
                fields.append(("keywords[]", keyword))
            }
        } else if !language.isEmpty {
            fields.append(("language", language))
        }

        if !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            fields.append(("prompt", prompt))
        }
        return fields
    }

    /// On near-silent audio the gpt-4o models can return their own prompt,
    /// wrapped as "context: ###", instead of a transcript.
    static func isPromptEcho(_ text: String, prompt: String) -> Bool {
        let text = text.lowercased()
        if text.hasPrefix("context:") && text.contains("###") {
            return true
        }
        let firstPromptLine = prompt
            .split(whereSeparator: \.isNewline)
            .first
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() } ?? ""
        return firstPromptLine.count >= 20 && text.contains(firstPromptLine)
    }

    public func transcribeAudio(
        fileURL: URL,
        model: String,
        language: String,
        prompt: String,
        keywords: [String] = []
    ) async throws -> String {
        try Task.checkCancellation()
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw OpenAIClientError.missingAPIKey
        }

        guard let url = URL(string: "https://api.openai.com/v1/audio/transcriptions") else {
            throw OpenAIClientError.invalidURL
        }

        let audioByteCount = try validatedAudioByteCount(fileURL)
        guard audioByteCount <= Self.maximumAudioUploadByteCount else {
            throw OpenAIClientError.audioFileTooLarge(
                actualBytes: audioByteCount,
                maximumBytes: Self.maximumAudioUploadByteCount
            )
        }

        var multipart = MultipartFormData()
        for field in Self.transcriptionFormFields(
            model: model,
            language: language,
            prompt: prompt,
            keywords: keywords
        ) {
            multipart.appendField(name: field.name, value: field.value)
        }

        try multipart.appendFile(
            name: "file",
            fileURL: fileURL,
            filename: fileURL.lastPathComponent,
            mimeType: mimeType(for: fileURL)
        )
        multipart.finalize()
        let finalizedMultipart = multipart
        let multipartContentType = finalizedMultipart.contentType
        let multipartContentLength = try finalizedMultipart.contentLength()

        let multipartURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("LocalFlow-multipart-\(UUID().uuidString)")
            .appendingPathExtension("body")
        defer { try? FileManager.default.removeItem(at: multipartURL) }

        let encodingTask = Task.detached(priority: .utility) {
            try finalizedMultipart.write(to: multipartURL)
        }
        try await withTaskCancellationHandler {
            try await encodingTask.value
        } onCancel: {
            encodingTask.cancel()
        }
        try Task.checkCancellation()

        let attemptTimeout = timeouts.transcription(
            uploadByteCount: Int64(clamping: multipartContentLength)
        )
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = attemptTimeout
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue(multipartContentType, forHTTPHeaderField: "Content-Type")
        request.setValue(
            String(multipartContentLength),
            forHTTPHeaderField: "Content-Length"
        )

        let (data, response) = try await send(
            request,
            uploadFileURL: multipartURL,
            attemptTimeout: attemptTimeout
        )
        try validate(response: response, data: data)

        let decoded = try JSONDecoder().decode(TranscriptionResponse.self, from: data)
        let text = decoded.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !Self.isPromptEcho(text, prompt: prompt) else {
            throw OpenAIClientError.emptyTranscription
        }

        return text
    }

    public func polish(text: String, model: String, systemPrompt: String, userPrompt: String) async throws -> String {
        try Task.checkCancellation()
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw OpenAIClientError.missingAPIKey
        }

        guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
            throw OpenAIClientError.invalidURL
        }

        let payload = ChatCompletionRequest(
            model: model,
            messages: [
                ChatMessage(role: "system", content: systemPrompt),
                ChatMessage(role: "user", content: userPrompt)
            ],
            temperature: 0.2
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = timeouts.polish
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await send(
            request,
            attemptTimeout: timeouts.polish
        )
        try validate(response: response, data: data)

        let decoded = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        let polishedText = decoded.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !polishedText.isEmpty else {
            throw OpenAIClientError.emptyPolishResponse
        }

        return polishedText
    }

    public func rewriteAsPrompt(
        text: String,
        model: String,
        systemPrompt: String,
        userPrompt: String
    ) async throws -> String {
        try Task.checkCancellation()
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw OpenAIClientError.missingAPIKey
        }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw OpenAIClientError.emptyTranscription
        }
        guard let url = URL(string: "https://api.openai.com/v1/responses") else {
            throw OpenAIClientError.invalidURL
        }

        let payload = PromptModeResponseRequest(
            model: model,
            instructions: systemPrompt,
            input: userPrompt,
            reasoning: .init(effort: "none"),
            text: .init(verbosity: "medium"),
            maxOutputTokens: 4_096,
            store: false
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = timeouts.promptMode
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await send(
            request,
            attemptTimeout: timeouts.promptMode
        )
        try validate(response: response, data: data)

        let decoded = try JSONDecoder().decode(
            PromptModeResponse.self,
            from: data
        )
        let prompt = decoded.output
            .flatMap { $0.content ?? [] }
            .filter { $0.type == "output_text" }
            .compactMap(\.text)
            .joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else {
            throw OpenAIClientError.emptyPromptResponse
        }
        return prompt
    }

    private func send(
        _ request: URLRequest,
        uploadFileURL: URL? = nil,
        attemptTimeout: TimeInterval
    ) async throws -> (Data, URLResponse) {
        let endpoint = request.url?.lastPathComponent ?? "unknown"
        let startedAt = ProcessInfo.processInfo.systemUptime

        for attempt in 1...retryPolicy.maxAttempts {
            try Task.checkCancellation()
            let result: (Data, URLResponse)

            do {
                result = try await perform(
                    request,
                    uploadFileURL: uploadFileURL,
                    attemptTimeout: attemptTimeout
                )
            } catch {
                try Task.checkCancellation()
                let elapsedMs = Self.elapsedMilliseconds(since: startedAt)
                guard attempt < retryPolicy.maxAttempts, Self.isTransientNetworkError(error) else {
                    diagnostics?(
                        "OpenAI request failed endpoint=\(endpoint) attempts=\(attempt) elapsedMs=\(elapsedMs) error=\(Self.describe(error))"
                    )
                    throw error
                }

                let delay = retryDelay(afterFailedAttempt: attempt, response: nil)
                diagnostics?(
                    "OpenAI request retry endpoint=\(endpoint) attempt=\(attempt)/\(retryPolicy.maxAttempts) elapsedMs=\(elapsedMs) delayMs=\(Int((delay * 1_000).rounded())) error=\(Self.describe(error))"
                )
                try await sleeper(delay)
                continue
            }

            if
                attempt < retryPolicy.maxAttempts,
                let httpResponse = result.1 as? HTTPURLResponse,
                isRetryableHTTPStatus(httpResponse.statusCode)
            {
                let delay = retryDelay(afterFailedAttempt: attempt, response: httpResponse)
                diagnostics?(
                    "OpenAI request retry endpoint=\(endpoint) attempt=\(attempt)/\(retryPolicy.maxAttempts) elapsedMs=\(Self.elapsedMilliseconds(since: startedAt)) delayMs=\(Int((delay * 1_000).rounded())) status=\(httpResponse.statusCode)"
                )
                try await sleeper(delay)
                continue
            }

            return result
        }

        // maxAttempts is clamped to at least one, so execution cannot reach this point.
        throw OpenAIClientError.invalidResponse
    }

    /// Runs one attempt under a wall-clock deadline. URLSession's own
    /// `timeoutInterval` only fires after that much *idle* time, so a link that
    /// trickles bytes or silently retransmits can hold an attempt far longer
    /// than a healthy request ever needs.
    private func perform(
        _ request: URLRequest,
        uploadFileURL: URL?,
        attemptTimeout: TimeInterval
    ) async throws -> (Data, URLResponse) {
        let session = sessionFactory()
        defer { session.finishTasksAndInvalidate() }
        return try await withThrowingTaskGroup(of: (Data, URLResponse).self) { group in
            group.addTask {
                if let uploadFileURL {
                    return try await session.upload(for: request, fromFile: uploadFileURL)
                }
                return try await session.data(for: request)
            }
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(attemptTimeout * 1_000_000_000))
                throw URLError(
                    .timedOut,
                    userInfo: [NSLocalizedDescriptionKey: "The request timed out."]
                )
            }
            defer { group.cancelAll() }
            guard let result = try await group.next() else {
                throw URLError(.timedOut)
            }
            return result
        }
    }

    private static func describe(_ error: Error) -> String {
        let nsError = error as NSError
        guard nsError.domain == NSURLErrorDomain else {
            return error.localizedDescription
        }
        return "urlError(\(nsError.code)) \(error.localizedDescription)"
    }

    private static func elapsedMilliseconds(since startedAt: TimeInterval) -> Int {
        Int(((ProcessInfo.processInfo.systemUptime - startedAt) * 1_000).rounded())
    }

    private func retryDelay(afterFailedAttempt attempt: Int, response: HTTPURLResponse?) -> TimeInterval {
        let exponentialDelay = min(
            retryPolicy.initialDelay * pow(2, Double(attempt - 1)),
            retryPolicy.maximumDelay
        )

        guard
            let retryAfterValue = response?.value(forHTTPHeaderField: "Retry-After"),
            let retryAfterDelay = TimeInterval(retryAfterValue),
            retryAfterDelay >= 0
        else {
            return exponentialDelay
        }

        return min(max(exponentialDelay, retryAfterDelay), retryPolicy.maximumDelay)
    }

    private func isRetryableHTTPStatus(_ statusCode: Int) -> Bool {
        statusCode == 429 || [500, 502, 503, 504].contains(statusCode)
    }

    /// A failure that never reached OpenAI's servers (or lost the answer on
    /// the way back), so the same request is worth sending again.
    public static func isTransientNetworkError(_ error: Error) -> Bool {
        let error = error as NSError
        guard error.domain == NSURLErrorDomain else {
            return false
        }

        switch URLError.Code(rawValue: error.code) {
        case .timedOut,
             .cannotFindHost,
             .cannotConnectToHost,
             .networkConnectionLost,
             .dnsLookupFailed,
             .notConnectedToInternet,
             .resourceUnavailable,
             .cannotLoadFromNetwork,
             .secureConnectionFailed,
             .backgroundSessionWasDisconnected:
            return true
        default:
            return false
        }
    }

    private func validate(response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw OpenAIClientError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let bodyData = data.prefix(Self.maximumErrorBodyByteCount)
            let body = String(data: bodyData, encoding: .utf8)
                ?? "<non-UTF8 body>"
            throw OpenAIClientError.badStatus(httpResponse.statusCode, body)
        }
    }

    private func validatedAudioByteCount(_ fileURL: URL) throws -> Int64 {
        let values: URLResourceValues
        do {
            values = try fileURL.resourceValues(
                forKeys: [.isRegularFileKey, .fileSizeKey]
            )
        } catch {
            throw OpenAIClientError.audioFileUnavailable
        }
        guard values.isRegularFile == true, let fileSize = values.fileSize else {
            throw OpenAIClientError.audioFileUnavailable
        }
        guard fileSize > 0 else {
            throw OpenAIClientError.audioFileEmpty
        }
        return Int64(fileSize)
    }

    private func mimeType(for fileURL: URL) -> String {
        switch fileURL.pathExtension.lowercased() {
        case "m4a":
            return "audio/mp4"
        case "mp3":
            return "audio/mpeg"
        case "wav":
            return "audio/wav"
        default:
            return "application/octet-stream"
        }
    }

    private static let maximumAudioUploadByteCount: Int64 = 25 * 1_024 * 1_024
    private static let maximumErrorBodyByteCount = 8 * 1_024
}

private struct TranscriptionResponse: Decodable {
    var text: String
}

private struct ChatCompletionRequest: Encodable {
    var model: String
    var messages: [ChatMessage]
    var temperature: Double
}

private struct ChatMessage: Codable {
    var role: String
    var content: String
}

private struct ChatCompletionResponse: Decodable {
    var choices: [Choice]

    struct Choice: Decodable {
        var message: ChatMessage
    }
}

private struct PromptModeResponseRequest: Encodable {
    struct Reasoning: Encodable {
        var effort: String
    }

    struct TextOptions: Encodable {
        var verbosity: String
    }

    var model: String
    var instructions: String
    var input: String
    var reasoning: Reasoning
    var text: TextOptions
    var maxOutputTokens: Int
    var store: Bool

    enum CodingKeys: String, CodingKey {
        case model
        case instructions
        case input
        case reasoning
        case text
        case maxOutputTokens = "max_output_tokens"
        case store
    }
}

private struct PromptModeResponse: Decodable {
    struct OutputItem: Decodable {
        var content: [Content]?
    }

    struct Content: Decodable {
        var type: String
        var text: String?
    }

    var output: [OutputItem]
}
