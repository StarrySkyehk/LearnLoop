import Foundation
import Combine

struct MockExamRecord: Codable, Identifiable, Hashable {
    let id: UUID
    let date: Date
    let score: Int
    let total: Int

    var percentage: Int {
        guard total > 0 else { return 0 }
        return Int((Double(score) / Double(total) * 100.0).rounded())
    }
}

private struct PersistedProgressState: Codable {
    var completedLessonIds: Set<String>
    var completedExampleIds: Set<String>
    var masteredQuestionIds: Set<String>
    var mistakeQuestionIds: Set<String>
    var bookmarkedFormulaIds: Set<String>
    var streakDays: Int
    var lastStudyDateString: String
    var mockExamHistory: [MockExamRecord]
    var largeTextMode: Bool
}

final class UserProgressStore: ObservableObject {
    @Published private(set) var completedLessonIds: Set<String> = []
    @Published private(set) var completedExampleIds: Set<String> = []
    @Published private(set) var masteredQuestionIds: Set<String> = []
    @Published private(set) var mistakeQuestionIds: Set<String> = []
    @Published private(set) var bookmarkedFormulaIds: Set<String> = []
    @Published private(set) var streakDays: Int = 0
    @Published private(set) var lastStudyDateString: String = ""
    @Published private(set) var mockExamHistory: [MockExamRecord] = []
    @Published var largeTextMode: Bool = false {
        didSet {
            save()
        }
    }

    private let userDefaults: UserDefaults
    private let storageKey = "com.starryskyehk.learnloop.progress.v1"

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        load()
    }

    // MARK: - Study Actions

    func isLessonCompleted(_ lessonId: String) -> Bool {
        completedLessonIds.contains(lessonId)
    }

    func toggleLessonCompleted(_ lessonId: String) {
        if completedLessonIds.contains(lessonId) {
            completedLessonIds.remove(lessonId)
        } else {
            completedLessonIds.insert(lessonId)
            touchStudyStreak()
        }
        save()
    }

    func isExampleCompleted(_ exampleId: String) -> Bool {
        completedExampleIds.contains(exampleId)
    }

    func markExampleCompleted(_ exampleId: String) {
        if !completedExampleIds.contains(exampleId) {
            completedExampleIds.insert(exampleId)
            touchStudyStreak()
            save()
        }
    }

    func isQuestionMastered(_ questionId: String) -> Bool {
        masteredQuestionIds.contains(questionId)
    }

    func isInMistakeNotebook(_ questionId: String) -> Bool {
        mistakeQuestionIds.contains(questionId)
    }

    func recordAnswer(questionId: String, isCorrect: Bool) {
        if isCorrect {
            masteredQuestionIds.insert(questionId)
            mistakeQuestionIds.remove(questionId)
        } else {
            mistakeQuestionIds.insert(questionId)
        }
        touchStudyStreak()
        save()
    }

    func toggleMistakeBookmark(questionId: String) {
        if mistakeQuestionIds.contains(questionId) {
            mistakeQuestionIds.remove(questionId)
        } else {
            mistakeQuestionIds.insert(questionId)
        }
        save()
    }

    func isFormulaBookmarked(_ formulaId: String) -> Bool {
        bookmarkedFormulaIds.contains(formulaId)
    }

    func toggleFormulaBookmark(_ formulaId: String) {
        if bookmarkedFormulaIds.contains(formulaId) {
            bookmarkedFormulaIds.remove(formulaId)
        } else {
            bookmarkedFormulaIds.insert(formulaId)
        }
        save()
    }

    func recordMockExam(score: Int, total: Int) {
        let record = MockExamRecord(id: UUID(), date: Date(), score: score, total: total)
        mockExamHistory.insert(record, at: 0)
        if mockExamHistory.count > 20 {
            mockExamHistory = Array(mockExamHistory.prefix(20))
        }
        touchStudyStreak()
        save()
    }

    func resetAllProgress() {
        completedLessonIds = []
        completedExampleIds = []
        masteredQuestionIds = []
        mistakeQuestionIds = []
        bookmarkedFormulaIds = []
        streakDays = 0
        lastStudyDateString = ""
        mockExamHistory = []
        save()
    }

    // MARK: - Progress Calculation

    func moduleProgress(for module: MathModule) -> Double {
        let totalItems = module.lessons.count + module.workedExamples.count + module.practiceQuestions.count
        guard totalItems > 0 else { return 0 }
        let doneLessons = module.lessons.filter { completedLessonIds.contains($0.id) }.count
        let doneExamples = module.workedExamples.filter { completedExampleIds.contains($0.id) }.count
        let doneQuestions = module.practiceQuestions.filter { masteredQuestionIds.contains($0.id) }.count
        return Double(doneLessons + doneExamples + doneQuestions) / Double(totalItems)
    }

    func stageProgress(for stage: StudyStage, modules: [MathModule]) -> Double {
        let stageModules = modules.filter { $0.stage == stage }
        guard !stageModules.isEmpty else { return 0 }
        let sum = stageModules.reduce(0.0) { $0 + moduleProgress(for: $1) }
        return sum / Double(stageModules.count)
    }

    func overallProgress(modules: [MathModule]) -> Double {
        guard !modules.isEmpty else { return 0 }
        let sum = modules.reduce(0.0) { $0 + moduleProgress(for: $1) }
        return sum / Double(modules.count)
    }

    func estimatedDSELevel(modules: [MathModule]) -> String {
        let zeroBase = stageProgress(for: .zeroBase, modules: modules)
        let secureTwo = stageProgress(for: .secureTwo, modules: modules)
        let pushThree = stageProgress(for: .pushThree, modules: modules)

        if secureTwo >= 0.75 && pushThree >= 0.65 {
            return "稳 2 冲 3 达成"
        } else if secureTwo >= 0.55 {
            return "Level 2 稳固中"
        } else if zeroBase >= 0.5 || secureTwo >= 0.25 {
            return "向 Level 2 迈进"
        } else {
            return "零基础热身中"
        }
    }

    func nextRecommendedModule(from modules: [MathModule]) -> MathModule? {
        let sorted = modules.sorted { $0.order < $1.order }
        return sorted.first { moduleProgress(for: $0) < 0.99 } ?? sorted.first
    }

    // MARK: - Streak & Persistence

    private func touchStudyStreak(today: Date = Date()) {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        let todayStr = formatter.string(from: today)

        if lastStudyDateString == todayStr {
            if streakDays == 0 { streakDays = 1 }
            return
        }

        if let yesterday = Calendar(identifier: .gregorian).date(byAdding: .day, value: -1, to: today),
           lastStudyDateString == formatter.string(from: yesterday) {
            streakDays += 1
        } else {
            streakDays = 1
        }
        lastStudyDateString = todayStr
    }

    private func load() {
        guard let data = userDefaults.data(forKey: storageKey),
              let state = try? JSONDecoder().decode(PersistedProgressState.self, from: data) else {
            return
        }
        completedLessonIds = state.completedLessonIds
        completedExampleIds = state.completedExampleIds
        masteredQuestionIds = state.masteredQuestionIds
        mistakeQuestionIds = state.mistakeQuestionIds
        bookmarkedFormulaIds = state.bookmarkedFormulaIds
        streakDays = state.streakDays
        lastStudyDateString = state.lastStudyDateString
        mockExamHistory = state.mockExamHistory
        largeTextMode = state.largeTextMode
    }

    private func save() {
        let state = PersistedProgressState(
            completedLessonIds: completedLessonIds,
            completedExampleIds: completedExampleIds,
            masteredQuestionIds: masteredQuestionIds,
            mistakeQuestionIds: mistakeQuestionIds,
            bookmarkedFormulaIds: bookmarkedFormulaIds,
            streakDays: streakDays,
            lastStudyDateString: lastStudyDateString,
            mockExamHistory: mockExamHistory,
            largeTextMode: largeTextMode
        )
        if let data = try? JSONEncoder().encode(state) {
            userDefaults.set(data, forKey: storageKey)
        }
    }
}
