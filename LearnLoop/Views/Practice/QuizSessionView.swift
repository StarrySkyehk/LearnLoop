import SwiftUI

struct QuizSessionView: View {
    let kind: QuizSessionKind

    @EnvironmentObject private var repository: CurriculumRepository
    @EnvironmentObject private var progressStore: UserProgressStore
    @Environment(\.dismiss) private var dismiss

    @State private var questions: [PracticeQuestion] = []
    @State private var currentIndex: Int = 0
    @State private var answers: [String: Int] = [:]
    @State private var hintLevel: Int = 0
    @State private var isSubmitted: Bool = false
    @State private var aiTutorContext: AITutorContext? = nil

    var body: some View {
        NavigationStack {
            Group {
                if questions.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 54))
                            .foregroundColor(AppTheme.emerald)
                        Text("暂时没有需要复习的错题！")
                            .font(.headline)
                        Text("错题本已经清空了，去试试「每日 5 题保命练」或「模拟小测」吧。")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        Button("返回") { dismiss() }
                            .buttonStyle(.borderedProminent)
                    }
                    .padding(32)
                } else if isSubmitted {
                    quizSummaryView
                } else {
                    activeQuestionView
                }
            }
            .background(AppTheme.groupedBackground)
            .navigationTitle(kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("退出") { dismiss() }
                }
            }
            .onAppear {
                loadQuestionsIfNeeded()
            }
            .sheet(item: $aiTutorContext) { ctx in
                AITutorSheetView(context: ctx)
            }
        }
    }

    private var activeQuestionView: some View {
        let q = questions[currentIndex]
        let chosen = answers[q.id]
        let moduleTitle = repository.module(forQuestionId: q.id)?.title ?? "DSE 数学"
        let letters = ["A", "B", "C", "D"]

        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("第 \(currentIndex + 1) / \(questions.count) 题")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(AppTheme.primaryBlue)
                    Spacer()
                    BadgePill(text: moduleTitle, color: AppTheme.indigo)
                }

                ProgressView(value: Double(currentIndex + 1), total: Double(questions.count))
                    .tint(AppTheme.primaryBlue)

                VStack(alignment: .leading, spacing: 10) {
                    BadgePill(text: q.kind.label, color: AppTheme.primaryBlue)
                    MathExpressionView(expression: q.prompt, fontSize: 17, weight: .bold, color: .primary)
                }
                .learnLoopCard(cornerRadius: 16)

                if kind != .mockExam {
                    HStack(spacing: 8) {
                        hintChip(level: 1, title: "提示1：思路")
                        hintChip(level: 2, title: "提示2：第一步")
                        hintChip(level: 3, title: "提示3：看解析")
                    }
                    if hintLevel >= 1 {
                        Text("思路：\(q.hint1Idea)")
                            .font(.footnote)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.amber.opacity(0.1)))
                    }
                    if hintLevel >= 2 {
                        MathExpressionView(expression: q.hint2FirstStep, fontSize: 14, weight: .semibold, color: .primary)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.primaryBlue.opacity(0.09)))
                    }
                    if hintLevel >= 3 && chosen == nil {
                        StepWalkthroughView(steps: q.solutionSteps, startCollapsed: false)
                    }
                }

                ForEach(Array(q.options.enumerated()), id: \.offset) { idx, option in
                    let isSelected = chosen == idx
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            answers[q.id] = idx
                        }
                        if kind != .mockExam {
                            progressStore.recordAnswer(questionId: q.id, isCorrect: idx == q.correctIndex)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Text(idx < letters.count ? letters[idx] : "\(idx + 1)")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(isSelected ? .white : .primary)
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(isSelected ? AppTheme.primaryBlue : AppTheme.tertiaryBackground))
                            MathExpressionView(expression: option, fontSize: 16, weight: .semibold, color: .primary)
                            Spacer()
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardBackground))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(isSelected ? AppTheme.primaryBlue : AppTheme.separator.opacity(0.25), lineWidth: isSelected ? 1.8 : 0.6)
                        )
                    }
                    .buttonStyle(.plain)
                }

                if kind != .mockExam, let c = chosen {
                    let isCorrect = c == q.correctIndex
                    let diag = c < q.wrongOptionDiagnoses.count ? q.wrongOptionDiagnoses[c] : ""
                    VStack(alignment: .leading, spacing: 8) {
                        Label(
                            isCorrect ? "答对了！" : "选错了，看这里防坑诊断：",
                            systemImage: isCorrect ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
                        )
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(isCorrect ? AppTheme.emerald : AppTheme.rose)
                        Text(diag)
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            aiTutorContext = makeAIContext(for: q, chosenIndex: c)
                        } label: {
                            Label("让 AI 老师再讲透这题", systemImage: "sparkles")
                                .font(.caption.weight(.bold))
                        }
                        .buttonStyle(.bordered)
                        .tint(AppTheme.indigo)
                    }
                    .learnLoopCard(cornerRadius: 14, borderColor: (isCorrect ? AppTheme.emerald : AppTheme.rose).opacity(0.35))

                    StepWalkthroughView(steps: q.solutionSteps, startCollapsed: false)
                }

                HStack(spacing: 12) {
                    if currentIndex > 0 {
                        Button("上一题") {
                            currentIndex -= 1
                            hintLevel = 0
                        }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)
                    }

                    if currentIndex < questions.count - 1 {
                        Button("下一题") {
                            currentIndex += 1
                            hintLevel = 0
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity)
                    } else {
                        Button("交卷看解析") {
                            finishQuiz()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.emerald)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 4)
            }
            .padding(16)
        }
    }

    private func hintChip(level: Int, title: String) -> some View {
        let active = hintLevel >= level
        return Button {
            withAnimation { hintLevel = max(hintLevel, level) }
        } label: {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundColor(active ? .white : AppTheme.amber)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 8).fill(active ? AppTheme.amber : AppTheme.amber.opacity(0.12)))
        }
        .buttonStyle(.plain)
    }

    private var quizSummaryView: some View {
        let correctCount = questions.filter { answers[$0.id] == $0.correctIndex }.count
        let pct = questions.isEmpty ? 0 : Int((Double(correctCount) / Double(questions.count) * 100).rounded())

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 10) {
                    ProgressRingView(
                        progress: questions.isEmpty ? 0 : Double(correctCount) / Double(questions.count),
                        color: pct >= 60 ? AppTheme.emerald : AppTheme.amber,
                        lineWidth: 8,
                        size: 84
                    )
                    Text("本次答对 \(correctCount) / \(questions.count) 题（\(pct)%）")
                        .font(.title3.weight(.bold))
                    Text(pct >= 70 ? "非常稳！保持下去完全达到冲 3 水平！" : (pct >= 50 ? "达到稳 2 基础线了！把下面错题的慢动作步骤看一遍就更稳。" : "没关系！零基础起步就是要多看下面每一步拆解，错题已自动收进错题急救本。"))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .learnLoopCard(cornerRadius: 18)

                Text("全卷逐题复盘（点「问 AI」可无限追问）")
                    .font(.headline)

                ForEach(Array(questions.enumerated()), id: \.element.id) { idx, q in
                    let chosen = answers[q.id]
                    let isCorrect = chosen == q.correctIndex
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("第 \(idx + 1) 题", systemImage: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(isCorrect ? AppTheme.emerald : AppTheme.rose)
                            Spacer()
                            Button {
                                aiTutorContext = makeAIContext(for: q, chosenIndex: chosen)
                            } label: {
                                Label("问 AI 老师", systemImage: "sparkles")
                                    .font(.caption.weight(.bold))
                            }
                            .buttonStyle(.bordered)
                            .tint(AppTheme.indigo)
                        }

                        MathExpressionView(expression: q.prompt, fontSize: 15, weight: .bold, color: .primary)
                        Text("正确答案：\(q.finalAnswer)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.emerald)

                        if let c = chosen, c < q.wrongOptionDiagnoses.count {
                            Text(q.wrongOptionDiagnoses[c])
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        StepWalkthroughView(steps: q.solutionSteps, startCollapsed: true)
                    }
                    .learnLoopCard(cornerRadius: 16)
                }

                Button("完成并返回") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
            }
            .padding(16)
        }
    }

    private func loadQuestionsIfNeeded() {
        guard questions.isEmpty else { return }
        let all = repository.allQuestions
        switch kind {
        case .dailyDrill:
            let unmastered = all.filter { !progressStore.isQuestionMastered($0.id) }
            let pool = unmastered.isEmpty ? all : unmastered
            questions = Array(pool.shuffled().prefix(5))
        case .mockExam:
            let secureQuestions = repository.modules
                .filter { $0.stage != .zeroBase }
                .flatMap { $0.practiceQuestions }
            questions = Array(secureQuestions.shuffled().prefix(10))
        case .mistakeReview:
            questions = all.filter { progressStore.mistakeQuestionIds.contains($0.id) }
        }
    }

    private func finishQuiz() {
        var score = 0
        for q in questions {
            let isCorrect = answers[q.id] == q.correctIndex
            if isCorrect { score += 1 }
            if answers[q.id] != nil {
                progressStore.recordAnswer(questionId: q.id, isCorrect: isCorrect)
            }
        }
        if kind == .mockExam {
            progressStore.recordMockExam(score: score, total: questions.count)
        }
        withAnimation {
            isSubmitted = true
        }
    }

    private func makeAIContext(for q: PracticeQuestion, chosenIndex: Int?) -> AITutorContext {
        let letters = ["A", "B", "C", "D"]
        let chosenStr: String? = chosenIndex.flatMap { idx in
            idx < q.options.count ? "\(letters[idx]). \(q.options[idx])" : nil
        }
        let correctStr = q.correctIndex < q.options.count ? "\(letters[q.correctIndex]). \(q.options[q.correctIndex])" : q.finalAnswer
        let stepsSummary = q.solutionSteps.map {
            "第\($0.stepNumber)步：\($0.beforeExpression) -> \($0.afterExpression)（\($0.plainExplanation)）"
        }.joined(separator: "\n")

        return AITutorContext(
            title: "刷题复盘追问",
            topicName: repository.module(forQuestionId: q.id)?.title ?? "DSE 数学",
            problemText: q.prompt,
            officialStepsSummary: stepsSummary,
            userChosenAnswer: chosenStr,
            correctAnswer: correctStr
        )
    }
}
