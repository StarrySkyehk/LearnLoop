import Foundation

enum StudyStage: String, Codable, CaseIterable, Identifiable {
    case zeroBase
    case secureTwo
    case pushThree

    var id: String { rawValue }

    var title: String {
        switch self {
        case .zeroBase:
            return "第 0 关：零基础急救"
        case .secureTwo:
            return "第 1 关：稳 2 必拿分"
        case .pushThree:
            return "第 2 关：冲 3 提分关"
        }
    }

    var shortBadge: String {
        switch self {
        case .zeroBase:
            return "零基础急救"
        case .secureTwo:
            return "稳 2 核心"
        case .pushThree:
            return "冲 3 提分"
        }
    }

    var subtitle: String {
        switch self {
        case .zeroBase:
            return "先把正负数、去括号、分数、移项过桥彻底弄懂，后面才不会听天书。"
        case .secureTwo:
            return "DSE Paper 1 最前面每年必送分的 7 大基础题型，拿下就稳稳踩上 Level 2！"
        case .pushThree:
            return "再多会 5 个套路固定的中等题（坐标/多边形/统计/变分/三角比），直接冲 Level 3！"
        }
    }

    var colorName: String {
        switch self {
        case .zeroBase:
            return "amber"
        case .secureTwo:
            return "blue"
        case .pushThree:
            return "emerald"
        }
    }
}

struct MathModule: Codable, Identifiable, Hashable {
    let id: String
    let order: Int
    let stage: StudyStage
    let title: String
    let englishTitle: String
    let dsePaperTerms: [String]
    let dseWeight: String
    let targetMinutes: Int
    let iconName: String
    let accentColorName: String
    let prerequisiteNote: String
    let introSummary: String
    let lessons: [ConceptLesson]
    let workedExamples: [WorkedExample]
    let practiceQuestions: [PracticeQuestion]
    let calculatorTip: CalculatorTip
    let examCheatNotes: [String]
}

struct ConceptLesson: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let plainAnalogy: String
    let coreFormula: String?
    let symbolExplanation: String
    let miniDemo: [String]
    let dumbMistakeWarning: String
}

struct WorkedExample: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let difficultyTag: String
    let dseStylePrompt: String
    let questionDecoder: [DecodedKeyword]
    let strategyOverview: String
    let steps: [TutorialStep]
    let finalAnswer: String
    let dseMarkingTip: String
}

struct DecodedKeyword: Codable, Identifiable, Hashable {
    var id: String { "\(examTerm)->\(plainMeaning)" }
    let examTerm: String
    let plainMeaning: String
}

struct TutorialStep: Codable, Identifiable, Hashable {
    let id: String
    let stepNumber: Int
    let actionTitle: String
    let beforeExpression: String
    let operationBadge: String
    let afterExpression: String
    let plainExplanation: String
    let ultraBasicNote: String
    let pitfallAlert: String?
}

enum QuestionKind: String, Codable, Hashable {
    case guidedStep
    case dseDrill

    var label: String {
        switch self {
        case .guidedStep:
            return "分步引导"
        case .dseDrill:
            return "DSE 实战"
        }
    }
}

struct PracticeQuestion: Codable, Identifiable, Hashable {
    let id: String
    let kind: QuestionKind
    let prompt: String
    let options: [String]
    let correctIndex: Int
    let wrongOptionDiagnoses: [String]
    let hint1Idea: String
    let hint2FirstStep: String
    let solutionSteps: [TutorialStep]
    let finalAnswer: String
    let dseTakeaway: String
}

struct CalculatorTip: Codable, Hashable {
    let title: String
    let modelName: String
    let scenario: String
    let buttonSequence: [String]
    let readingGuide: String
    let warningNote: String
}
