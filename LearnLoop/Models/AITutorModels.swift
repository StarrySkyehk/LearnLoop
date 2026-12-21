import Foundation
import CryptoKit

enum AIProviderPreset: String, Codable, CaseIterable, Identifiable {
    case deepSeek
    case openAI
    case openRouter
    case geminiOpenAI
    case custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .deepSeek:
            return "DeepSeek (性价比高/国内直连)"
        case .openAI:
            return "OpenAI 官方"
        case .openRouter:
            return "OpenRouter (聚合多模型)"
        case .geminiOpenAI:
            return "Google Gemini (OpenAI 兼容)"
        case .custom:
            return "自定义 OpenAI 兼容接口 / 中转"
        }
    }

    var shortName: String {
        switch self {
        case .deepSeek:
            return "DeepSeek"
        case .openAI:
            return "OpenAI"
        case .openRouter:
            return "OpenRouter"
        case .geminiOpenAI:
            return "Gemini"
        case .custom:
            return "自定义"
        }
    }

    var defaultBaseURL: String {
        switch self {
        case .deepSeek:
            return "https://api.deepseek.com/v1"
        case .openAI:
            return "https://api.openai.com/v1"
        case .openRouter:
            return "https://openrouter.ai/api/v1"
        case .geminiOpenAI:
            return "https://generativelanguage.googleapis.com/v1beta/openai"
        case .custom:
            return "https://api.openai.com/v1"
        }
    }

    var defaultModel: String {
        switch self {
        case .deepSeek:
            return "deepseek-chat"
        case .openAI:
            return "gpt-4o-mini"
        case .openRouter:
            return "openai/gpt-4o-mini"
        case .geminiOpenAI:
            return "gemini-2.5-flash"
        case .custom:
            return "gpt-4o-mini"
        }
    }

    var suggestedModels: [String] {
        switch self {
        case .deepSeek:
            return ["deepseek-chat", "deepseek-reasoner"]
        case .openAI:
            return ["gpt-4o-mini", "gpt-4.1-mini", "gpt-4o"]
        case .openRouter:
            return ["openai/gpt-4o-mini", "google/gemini-2.5-flash", "deepseek/deepseek-chat"]
        case .geminiOpenAI:
            return ["gemini-2.5-flash", "gemini-2.5-pro"]
        case .custom:
            return ["gpt-4o-mini", "gemini-2.5-flash", "qwen-vl-max", "deepseek-chat"]
        }
    }

    var setupHint: String {
        switch self {
        case .deepSeek:
            return "到 platform.deepseek.com 创建 API Key，模型填 deepseek-chat 即可。注意：DeepSeek 纯文本接口可能不支持上传题目图片，如需拍照搜题推荐 OpenAI / Gemini / OpenRouter。"
        case .openAI:
            return "填 OpenAI 的 sk-... Key，推荐 gpt-4o-mini，讲数学步骤清晰、支持拍照识图又省钱。"
        case .openRouter:
            return "一个 Key 可切换多种模型，推荐 openai/gpt-4o-mini 或 google/gemini-2.5-flash（均支持拍照识图）。"
        case .geminiOpenAI:
            return "使用 Google AI Studio 的 API Key，通过 OpenAI 兼容地址调用 Gemini，支持拍照识图。"
        case .custom:
            return "支持任何兼容 /v1/chat/completions 格式的中转站或本地部署（如需识图，请选择支持 Vision 的模型）。"
        }
    }
}

struct AIConfiguration: Codable, Equatable {
    var providerPreset: AIProviderPreset
    var baseURL: String
    var modelName: String
    var temperature: Double
    var extraInstruction: String
    var enableStreaming: Bool

    init(
        providerPreset: AIProviderPreset,
        baseURL: String,
        modelName: String,
        temperature: Double,
        extraInstruction: String,
        enableStreaming: Bool = true
    ) {
        self.providerPreset = providerPreset
        self.baseURL = baseURL
        self.modelName = modelName
        self.temperature = temperature
        self.extraInstruction = extraInstruction
        self.enableStreaming = enableStreaming
    }

    enum CodingKeys: String, CodingKey {
        case providerPreset
        case baseURL
        case modelName
        case temperature
        case extraInstruction
        case enableStreaming
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        providerPreset = try container.decode(AIProviderPreset.self, forKey: .providerPreset)
        baseURL = try container.decode(String.self, forKey: .baseURL)
        modelName = try container.decode(String.self, forKey: .modelName)
        temperature = try container.decode(Double.self, forKey: .temperature)
        extraInstruction = try container.decode(String.self, forKey: .extraInstruction)
        enableStreaming = try container.decodeIfPresent(Bool.self, forKey: .enableStreaming) ?? true
    }

    static let `default` = AIConfiguration(
        providerPreset: .deepSeek,
        baseURL: AIProviderPreset.deepSeek.defaultBaseURL,
        modelName: AIProviderPreset.deepSeek.defaultModel,
        temperature: 0.3,
        extraInstruction: "",
        enableStreaming: true
    )
}

struct AITutorContext: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let topicName: String
    let problemText: String
    let officialStepsSummary: String
    let userChosenAnswer: String?
    let correctAnswer: String?

    static let general = AITutorContext(
        title: "自由问数学题",
        topicName: "HKDSE 数学（Compulsory Part）",
        problemText: "",
        officialStepsSummary: "",
        userChosenAnswer: nil,
        correctAnswer: nil
    )

    /// Deterministic key used to persist chat history and draft input per topic/question.
    var storageKey: String {
        if problemText.isEmpty && officialStepsSummary.isEmpty && userChosenAnswer == nil && correctAnswer == nil {
            return "general"
        }
        let seed = "\(topicName)|\(title)|\(problemText.prefix(240))"
        let digest = SHA256.hash(data: Data(seed.utf8))
        return digest.prefix(12).map { String(format: "%02x", $0) }.joined()
    }

    func buildInitialPromptSummary() -> String {
        var lines: [String] = []
        lines.append("【当前学习专题】\(topicName)")
        lines.append("【内容标题】\(title)")
        if !problemText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("【题目 / 知识点内容】\n\(problemText)")
        }
        if let chosen = userChosenAnswer, !chosen.isEmpty {
            lines.append("【我刚才选的错误答案】\(chosen)")
        }
        if let correct = correctAnswer, !correct.isEmpty {
            lines.append("【参考正确答案】\(correct)")
        }
        if !officialStepsSummary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("【软件里已有的步骤摘要】\n\(officialStepsSummary)")
        }
        return lines.joined(separator: "\n\n")
    }
}

enum AIChatRole: String, Codable {
    case user
    case assistant
}

struct AIChatMessage: Identifiable, Codable, Equatable {
    let id: UUID
    let role: AIChatRole
    var content: String
    let timestamp: Date
    let isError: Bool
    let imageFileName: String?

    init(
        id: UUID = UUID(),
        role: AIChatRole,
        content: String,
        timestamp: Date = Date(),
        isError: Bool = false,
        imageFileName: String? = nil
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
        self.isError = isError
        self.imageFileName = imageFileName
    }
}

struct AITutorChatSession: Codable, Equatable {
    var messages: [AIChatMessage]
    var draftText: String
    var draftImageFileName: String?
    var updatedAt: Date

    init(
        messages: [AIChatMessage] = [],
        draftText: String = "",
        draftImageFileName: String? = nil,
        updatedAt: Date = Date()
    ) {
        self.messages = messages
        self.draftText = draftText
        self.draftImageFileName = draftImageFileName
        self.updatedAt = updatedAt
    }

    var isEmpty: Bool {
        messages.isEmpty
            && draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && draftImageFileName == nil
    }
}
