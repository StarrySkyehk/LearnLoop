import Foundation

enum AITutorError: LocalizedError {
    case missingAPIKey
    case invalidBaseURL
    case httpError(statusCode: Int, message: String)
    case emptyResponse
    case decodingError(String)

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
        }
    }
}

private struct OpenAIChatRequest: Encodable {
    struct Message: Encodable {
        let role: String
        let content: String
    }

    let model: String
    let messages: [Message]
    let temperature: Double
    let max_tokens: Int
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

final class AITutorService: ObservableObject {
    @Published var configuration: AIConfiguration
    @Published var apiKey: String

    private let userDefaults: UserDefaults
    private let keyStorage: APIKeyStorage
    private let session: URLSession
    private let configStorageKey = "com.starryskyehk.learnloop.ai.config.v1"

    init(
        userDefaults: UserDefaults = .standard,
        keyStorage: APIKeyStorage = KeychainHelper(),
        session: URLSession = .shared
    ) {
        self.userDefaults = userDefaults
        self.keyStorage = keyStorage
        self.session = session

        if let data = userDefaults.data(forKey: configStorageKey),
           let decoded = try? JSONDecoder().decode(AIConfiguration.self, from: data) {
            self.configuration = decoded
        } else {
            self.configuration = .default
        }
        self.apiKey = keyStorage.loadAPIKey()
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
                content: Self.buildSystemPrompt(
                    context: context,
                    extraInstruction: configuration.extraInstruction
                )
            )
        ]

        for msg in history where !msg.isError {
            apiMessages.append(
                OpenAIChatRequest.Message(role: msg.role.rawValue, content: msg.content)
            )
        }

        let modelToUse = configuration.modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload = OpenAIChatRequest(
            model: modelToUse.isEmpty ? configuration.providerPreset.defaultModel : modelToUse,
            messages: apiMessages,
            temperature: configuration.temperature,
            max_tokens: 1200
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AITutorError.emptyResponse
        }

        if !(200...299).contains(httpResponse.statusCode) {
            let decodedErr = try? JSONDecoder().decode(OpenAIChatResponse.self, from: data)
            let serverMsg = decodedErr?.error?.message
                ?? String(data: data, encoding: .utf8)
                ?? "未知错误"
            throw AITutorError.httpError(
                statusCode: httpResponse.statusCode,
                message: String(serverMsg.prefix(240))
            )
        }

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
}
