import Foundation

enum AITutorError: LocalizedError {
    case missingAPIKey
    case invalidBaseURL
    case httpError(statusCode: Int, message: String)
    case emptyResponse
    case decodingError(String)
    case visionNotSupported(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "还没有填写 API Key。请先点击右上角「API 设置」填好你的 Key。"
        case .invalidBaseURL:
            return "接口地址 (Base URL) 格式不正确，请检查是否以 https:// 或 http:// 开头。"
        case let .httpError(statusCode, message):
            switch statusCode {
            case 401:
                return "API Key 无效或已过期（HTTP 401）。请检查 Key 有没有多复制空格。"
            case 402, 403:
                return "账号额度不足或没有权限访问该模型（HTTP \(statusCode)）：\(message)"
            case 404:
                return "找不到接口路径或模型名称不存在（HTTP 404）。请检查 Base URL 和模型名称。"
            case 429:
                return "请求太频繁或额度用完了（HTTP 429），稍等几秒再试。"
            default:
                return "服务器返回错误（HTTP \(statusCode)）：\(message)"
            }
        case .emptyResponse:
            return "AI 返回了空白内容，请再试一次。"
        case let .decodingError(detail):
            return "解析 AI 回复失败：\(detail)"
        case let .visionNotSupported(detail):
            return "当前模型可能不支持上传图片（例如部分纯文本模型）。请到「API 设置」换成支持识图的模型（如 gpt-4o-mini / gpt-4o / gemini-2.5-flash / qwen-vl-max）。\n详情：\(detail)"
        }
    }
}

private struct OpenAIChatRequest: Encodable {
    enum MessageContent: Encodable {
        case text(String)
        case parts([ContentPart])

        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case let .text(string):
                try container.encode(string)
            case let .parts(parts):
                try container.encode(parts)
            }
        }
    }

    struct ContentPart: Encodable {
        struct ImageURL: Encodable {
            let url: String
        }

        let type: String
        let text: String?
        let image_url: ImageURL?

        static func textPart(_ value: String) -> ContentPart {
            ContentPart(type: "text", text: value, image_url: nil)
        }

        static func imagePart(dataURL: String) -> ContentPart {
            ContentPart(type: "image_url", text: nil, image_url: ImageURL(url: dataURL))
        }
    }

    struct Message: Encodable {
        let role: String
        let content: MessageContent
    }

    let model: String
    let messages: [Message]
    let temperature: Double
    let max_tokens: Int
    let stream: Bool
}

private struct OpenAIChatResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            let content: String?
        }
        let message: Message
    }

    struct APIErrorBody: Decodable {
        let message: String?
    }

    let choices: [Choice]?
    let error: APIErrorBody?
}

private struct OpenAIStreamChunk: Decodable {
    struct Choice: Decodable {
        struct Delta: Decodable {
            let content: String?
        }
        let delta: Delta?
    }

    struct APIErrorBody: Decodable {
        let message: String?
    }

    let choices: [Choice]?
    let error: APIErrorBody?
}

final class AITutorService: ObservableObject {
    @Published var configuration: AIConfiguration
    @Published var apiKey: String

    private let userDefaults: UserDefaults
    private let keyStorage: APIKeyStorage
    private let session: URLSession
    private let mediaDirectory: URL
    private let configStorageKey = "com.starryskyehk.learnloop.ai.config.v1"
    private let sessionsStorageKey = "com.starryskyehk.learnloop.ai.sessions.v1"
    private let maxStoredSessions = 40

    private var cachedSessions: [String: AITutorChatSession] = [:]

    init(
        userDefaults: UserDefaults = .standard,
        keyStorage: APIKeyStorage = KeychainHelper(),
        session: URLSession = .shared,
        mediaDirectory: URL = AITutorMediaStore.defaultDirectory
    ) {
        self.userDefaults = userDefaults
        self.keyStorage = keyStorage
        self.session = session
        self.mediaDirectory = mediaDirectory

        if let data = userDefaults.data(forKey: configStorageKey),
           let decoded = try? JSONDecoder().decode(AIConfiguration.self, from: data) {
            self.configuration = decoded
        } else {
            self.configuration = .default
        }
        self.apiKey = keyStorage.loadAPIKey()
        self.cachedSessions = Self.loadAllSessions(from: userDefaults, key: sessionsStorageKey)
    }

    var isConfigured: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && Self.normalizedChatCompletionsURL(from: configuration.baseURL) != nil
    }

    func saveConfiguration(config: AIConfiguration, newAPIKey: String) {
        self.configuration = config
        if let encoded = try? JSONEncoder().encode(config) {
            userDefaults.set(encoded, forKey: configStorageKey)
        }
        let trimmedKey = newAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        self.apiKey = trimmedKey
        keyStorage.saveAPIKey(trimmedKey)
    }

    func clearAPIKey() {
        self.apiKey = ""
        keyStorage.deleteAPIKey()
    }

    // MARK: - Persistent Chat Sessions (messages + draft input + draft image)

    func loadSession(for contextKey: String) -> AITutorChatSession {
        cachedSessions[contextKey] ?? AITutorChatSession()
    }

    func saveSession(_ chatSession: AITutorChatSession, for contextKey: String) {
        if chatSession.isEmpty {
            cachedSessions.removeValue(forKey: contextKey)
        } else {
            var updated = chatSession
            updated.updatedAt = Date()
            cachedSessions[contextKey] = updated
            pruneOldSessionsIfNeeded()
        }
        persistSessions()
    }

    func clearSession(for contextKey: String) {
        guard let existing = cachedSessions.removeValue(forKey: contextKey) else {
            return
        }
        // Clean up disk images referenced by this cleared session
        for msg in existing.messages {
            if let fileName = msg.imageFileName {
                AITutorMediaStore.deleteImage(fileName: fileName, directory: mediaDirectory)
            }
        }
        if let draftFile = existing.draftImageFileName {
            AITutorMediaStore.deleteImage(fileName: draftFile, directory: mediaDirectory)
        }
        persistSessions()
    }

    private func pruneOldSessionsIfNeeded() {
        guard cachedSessions.count > maxStoredSessions else { return }
        let sorted = cachedSessions.sorted { $0.value.updatedAt > $1.value.updatedAt }
        let toDrop = sorted.dropFirst(maxStoredSessions)
        for (key, value) in toDrop {
            for msg in value.messages {
                if let fileName = msg.imageFileName {
                    AITutorMediaStore.deleteImage(fileName: fileName, directory: mediaDirectory)
                }
            }
            if let draftFile = value.draftImageFileName {
                AITutorMediaStore.deleteImage(fileName: draftFile, directory: mediaDirectory)
            }
            cachedSessions.removeValue(forKey: key)
        }
    }

    private func persistSessions() {
        if let data = try? JSONEncoder().encode(cachedSessions) {
            userDefaults.set(data, forKey: sessionsStorageKey)
        }
    }

    private static func loadAllSessions(from defaults: UserDefaults, key: String) -> [String: AITutorChatSession] {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([String: AITutorChatSession].self, from: data) else {
            return [:]
        }
        return decoded
    }

    // MARK: - URL Normalization

    static func normalizedChatCompletionsURL(from rawBaseURL: String) -> URL? {
        var trimmed = rawBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        guard let parsed = URL(string: trimmed),
              let scheme = parsed.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              parsed.host != nil else {
            return nil
        }

        if trimmed.hasSuffix("/chat/completions") {
            return URL(string: trimmed)
        }
        if trimmed.hasSuffix("/v1") || trimmed.hasSuffix("/openai") {
            return URL(string: "\(trimmed)/chat/completions")
        }
        return URL(string: "\(trimmed)/v1/chat/completions")
    }

    // MARK: - System Prompt

    static func buildSystemPrompt(context: AITutorContext, extraInstruction: String) -> String {
        var prompt = """
        你是一位非常有耐心、专攻香港 HKDSE 数学（Compulsory Part，目标 Level 2–3 稳2冲3）的私人补习老师。
        你面对的学生自认数学零基础，很容易在正负号、移项、分数、去括号上卡壳。

        请严格遵守以下教学原则：
        1. 用最通俗、像朋友聊天一样的简体中文讲解，绝对不要跳过任何基础心算步骤（例如：-2 × 3 = -6，移项时正变负都要写清楚）。
        2. 每次一步只讲一个动作，多用序号和分行排版，让手机屏幕看起来清爽易读。
        3. 如果涉及 DSE 考卷常见英文或繁体术语（例如 Subject 主项、Factorize 因式分解、Marked price 标价），顺便用括号标注一下，帮学生认字。
        4. 如果学生选错了答案，先温柔指出“你这个想法很常见，错在……”，再带他走一遍正确路径。
        5. 多给学生打气，如果适用的话提醒 Casio fx-50FH II / fx-3650P II 怎么按计算器验算、以及 DSE Paper 1 写哪一步就能稳拿 M 分（步骤分）。
        6. 如果学生上传了题目图片，请先用一句话确认你从图片里读到的题目内容，再从第一步开始超详细慢动作拆解。
        7. 【非常重要——排版格式要求】绝对不要输出任何 LaTeX 公式代码！禁止使用 $...$、$$...$$、\\(...\\)、\\[...\\]、\\frac、\\sqrt、\\times、\\div、\\pm、\\leq、\\geq、\\text 等反斜杠指令。请直接使用手机上清晰易读的普通数学符号：×、÷、±、≤、≥、≠、≈、√、π、θ、∠、△、°、x²、x³、aₙ，分数请直接写成 (分子)/(分母) 或 分子/分母，例如 x = (-b ± √(b² - 4ac)) / (2a)。
        """

        let contextBlock = context.buildInitialPromptSummary()
        if !contextBlock.isEmpty {
            prompt += "\n\n以下是学生正在看的当前题目/知识点背景：\n\(contextBlock)"
        }

        let extra = extraInstruction.trimmingCharacters(in: .whitespacesAndNewlines)
        if !extra.isEmpty {
            prompt += "\n\n学生的额外要求：\(extra)"
        }
        return prompt
    }

    // MARK: - SSE Line Parsing

    /// Parses one line from an OpenAI-compatible Server-Sent Events stream.
    /// Returns:
    /// - `.delta(String)` when content text chunk is present
    /// - `.done` when `data: [DONE]` is received
    /// - `.ignore` for comments, empty lines, keep-alives, or metadata chunks without content delta
    enum SSEParseResult: Equatable {
        case delta(String)
        case done
        case ignore
    }

    static func parseSSELine(_ rawLine: String) -> SSEParseResult {
        let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("data:") else {
            return .ignore
        }
        let payload = trimmed.dropFirst(5).trimmingCharacters(in: .whitespaces)
        if payload == "[DONE]" {
            return .done
        }
        guard !payload.isEmpty, let data = payload.data(using: .utf8) else {
            return .ignore
        }
        guard let chunk = try? JSONDecoder().decode(OpenAIStreamChunk.self, from: data) else {
            return .ignore
        }
        if let content = chunk.choices?.first?.delta?.content, !content.isEmpty {
            return .delta(content)
        }
        return .ignore
    }

    // MARK: - Networking

    func testConnection() async throws -> String {
        let reply = try await sendChat(
            history: [
                AIChatMessage(role: .user, content: "请只回复：连接成功！我是你的 DSE 数学 AI 老师。")
            ],
            context: .general
        )
        return reply
    }

    func sendChat(history: [AIChatMessage], context: AITutorContext) async throws -> String {
        let hasImages = history.contains { $0.imageFileName != nil }
        let request = try buildRequest(history: history, context: context, stream: false)
        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AITutorError.emptyResponse
        }

        if !(200...299).contains(httpResponse.statusCode) {
            throw mapHTTPError(statusCode: httpResponse.statusCode, data: data, hasImages: hasImages)
        }

        return try decodeStandardResponse(data: data)
    }

    /// Streams chat completion deltas via SSE (`stream: true`).
    /// Falls back cleanly to standard JSON decoding if a relay ignores `stream: true`.
    func sendChatStream(
        history: [AIChatMessage],
        context: AITutorContext,
        onChunk: @escaping @MainActor (String) -> Void
    ) async throws -> String {
        let hasImages = history.contains { $0.imageFileName != nil }
        let request = try buildRequest(history: history, context: context, stream: true)

        let (bytes, response) = try await session.bytes(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AITutorError.emptyResponse
        }

        let contentType = (httpResponse.value(forHTTPHeaderField: "Content-Type") ?? "").lowercased()

        if !(200...299).contains(httpResponse.statusCode) {
            var errorData = Data()
            for try await byte in bytes {
                errorData.append(byte)
                if errorData.count > 16_384 { break }
            }
            throw mapHTTPError(statusCode: httpResponse.statusCode, data: errorData, hasImages: hasImages)
        }

        // If relay returned plain JSON instead of SSE, decode normally and emit smoothly
        if !contentType.contains("event-stream") {
            var rawData = Data()
            for try await byte in bytes {
                try Task.checkCancellation()
                rawData.append(byte)
            }
            // Some relays omit `text/event-stream` header even when sending SSE lines
            if let asText = String(data: rawData, encoding: .utf8),
               asText.contains("data:") && asText.contains("\"delta\"") {
                var full = ""
                for line in asText.components(separatedBy: .newlines) {
                    if case let .delta(chunk) = Self.parseSSELine(line) {
                        full.append(chunk)
                        await onChunk(chunk)
                    }
                }
                let trimmed = full.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    return trimmed
                }
            }
            let fullReply = try decodeStandardResponse(data: rawData)
            await emitSimulatedTypewriter(fullReply, onChunk: onChunk)
            return fullReply
        }

        var accumulated = ""
        for try await line in bytes.lines {
            try Task.checkCancellation()
            switch Self.parseSSELine(line) {
            case let .delta(chunk):
                accumulated.append(chunk)
                await onChunk(chunk)
            case .done:
                let final = accumulated.trimmingCharacters(in: .whitespacesAndNewlines)
                if final.isEmpty {
                    throw AITutorError.emptyResponse
                }
                return final
            case .ignore:
                continue
            }
        }

        let final = accumulated.trimmingCharacters(in: .whitespacesAndNewlines)
        if final.isEmpty {
            throw AITutorError.emptyResponse
        }
        return final
    }

    // MARK: - Helpers

    private func buildRequest(
        history: [AIChatMessage],
        context: AITutorContext,
        stream: Bool
    ) throws -> URLRequest {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw AITutorError.missingAPIKey
        }
        guard let url = Self.normalizedChatCompletionsURL(from: configuration.baseURL) else {
            throw AITutorError.invalidBaseURL
        }

        var apiMessages: [OpenAIChatRequest.Message] = [
            OpenAIChatRequest.Message(
                role: "system",
                content: .text(
                    Self.buildSystemPrompt(
                        context: context,
                        extraInstruction: configuration.extraInstruction
                    )
                )
            )
        ]

        for msg in history where !msg.isError {
            if msg.role == .user,
               let fileName = msg.imageFileName,
               let dataURL = AITutorMediaStore.loadBase64DataURL(fileName: fileName, directory: mediaDirectory) {
                let promptText = msg.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? "请当我是零基础，看图帮我一步步拆解这道数学题。"
                    : msg.content
                apiMessages.append(
                    OpenAIChatRequest.Message(
                        role: msg.role.rawValue,
                        content: .parts([
                            .textPart(promptText),
                            .imagePart(dataURL: dataURL)
                        ])
                    )
                )
            } else {
                apiMessages.append(
                    OpenAIChatRequest.Message(
                        role: msg.role.rawValue,
                        content: .text(msg.content)
                    )
                )
            }
        }

        let modelToUse = configuration.modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload = OpenAIChatRequest(
            model: modelToUse.isEmpty ? configuration.providerPreset.defaultModel : modelToUse,
            messages: apiMessages,
            temperature: configuration.temperature,
            max_tokens: 1500,
            stream: stream
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(stream ? "text/event-stream" : "application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.withoutEscapingSlashes]
        request.httpBody = try encoder.encode(payload)
        return request
    }

    private func decodeStandardResponse(data: Data) throws -> String {
        do {
            let decoded = try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
            if let text = decoded.choices?.first?.message.content?
                .trimmingCharacters(in: .whitespacesAndNewlines),
               !text.isEmpty {
                return text
            }
            throw AITutorError.emptyResponse
        } catch let error as AITutorError {
            throw error
        } catch {
            throw AITutorError.decodingError(error.localizedDescription)
        }
    }

    private func mapHTTPError(statusCode: Int, data: Data, hasImages: Bool) -> AITutorError {
        let decodedErr = try? JSONDecoder().decode(OpenAIChatResponse.self, from: data)
        let serverMsg = decodedErr?.error?.message
            ?? String(data: data, encoding: .utf8)
            ?? "未知错误"
        let snippet = String(serverMsg.prefix(240))
        let lower = snippet.lowercased()
        if hasImages && (statusCode == 400 || statusCode == 422)
            && (lower.contains("image") || lower.contains("vision") || lower.contains("multimodal") || lower.contains("unknown variant") || lower.contains("expected a string")) {
            return .visionNotSupported(snippet)
        }
        return .httpError(statusCode: statusCode, message: snippet)
    }

    private func emitSimulatedTypewriter(
        _ fullText: String,
        onChunk: @escaping @MainActor (String) -> Void
    ) async {
        let chunkSize = max(4, min(14, fullText.count / 45))
        var index = fullText.startIndex
        while index < fullText.endIndex {
            if Task.isCancelled { break }
            let end = fullText.index(index, offsetBy: chunkSize, limitedBy: fullText.endIndex) ?? fullText.endIndex
            await onChunk(String(fullText[index..<end]))
            index = end
            try? await Task.sleep(nanoseconds: 25_000_000)
        }
    }
}
