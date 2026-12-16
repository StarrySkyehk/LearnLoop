import Foundation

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
            return ["openai/gpt-4o-mini", "deepseek/deepseek-chat", "google/gemini-2.5-flash"]
        case .geminiOpenAI:
            return ["gemini-2.5-flash", "gemini-2.5-pro"]
        case .custom:
            return ["gpt-4o-mini", "deepseek-chat", "qwen-plus"]
        }
    }

    var setupHint: String {
        switch self {
        case .deepSeek:
            return "到 platform.deepseek.com 创建 API Key，模型填 deepseek-chat 即可，非常便宜。"
        case .openAI:
            return "填 OpenAI 的 sk-... Key，推荐 gpt-4o-mini，讲数学步骤清晰又省钱。"
        case .openRouter:
            return "一个 Key 可切换多种模型，注意模型名要带前缀（如 openai/gpt-4o-mini）。"
        case .geminiOpenAI:
            return "使用 Google AI Studio 的 API Key，通过 OpenAI 兼容地址调用 Gemini。"
        case .custom:
            return "支持任何兼容 /v1/chat/completions 格式的中转站或本地部署（如 OneAPI / Ollama）。"
        }
    }
}

struct AIConfiguration: Codable, Equatable {
    var providerPreset: AIProviderPreset
    var baseURL: String
    var modelName: String
    var temperature: Double
    var extraInstruction: String

    static let `default` = AIConfiguration(
        providerPreset: .deepSeek,
        baseURL: AIProviderPreset.deepSeek.defaultBaseURL,
        modelName: AIProviderPreset.deepSeek.defaultModel,
        temperature: 0.3,
        extraInstruction: ""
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

struct AIChatMessage: Identifiable, Equatable {
    let id: UUID
    let role: AIChatRole
    let content: String
    let timestamp: Date
    let isError: Bool

    init(
        id: UUID = UUID(),
        role: AIChatRole,
        content: String,
        timestamp: Date = Date(),
        isError: Bool = false
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
        self.isError = isError
    }
}
