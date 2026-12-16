import Foundation

struct CheatSheetBundle: Codable {
    let formulaGroups: [FormulaGroup]
    let calculatorGuides: [CalculatorGuideItem]
    let examStrategies: [ExamStrategySection]
}

struct FormulaGroup: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let colorName: String
    let formulas: [FormulaItem]
}

struct FormulaItem: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let englishName: String
    let expression: String
    let plainMeaning: String
    let memoryHook: String
    let dseFrequency: String
}

struct CalculatorGuideItem: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let badge: String
    let whenToUse: String
    let buttonSequence: [String]
    let exampleInput: String
    let expectedOutput: String
    let warningNote: String
}

struct ExamStrategySection: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let iconName: String
    let points: [ExamStrategyPoint]
}

struct ExamStrategyPoint: Codable, Identifiable, Hashable {
    let id: String
    let heading: String
    let detail: String
    let tipHighlight: String
}
