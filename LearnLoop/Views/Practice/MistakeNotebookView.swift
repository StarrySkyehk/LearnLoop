import SwiftUI

struct MistakeNotebookView: View {
    @EnvironmentObject private var repository: CurriculumRepository
    @EnvironmentObject private var progressStore: UserProgressStore

    @State private var showRetryQuiz: Bool = false
    @State private var aiTutorContext: AITutorContext? = nil

    private var mistakeQuestions: [PracticeQuestion] {
        repository.allQuestions.filter { progressStore.mistakeQuestionIds.contains($0.id) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if mistakeQuestions.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 46))
                            .foregroundColor(AppTheme.emerald)
                        Text("错题急救本目前是空的")
                            .font(.headline)
                        Text("做练习时如果答错，或者点击右上角「标为不懂」，题目就会自动收在这里给你重点复习。")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(32)
                    .learnLoopCard(cornerRadius: 16)
                } else {
                    Button {
                        showRetryQuiz = true
                    } label: {
                        Label("开始消灭错题（共 \(mistakeQuestions.count) 题）", systemImage: "flame.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.rose)

                    ForEach(mistakeQuestions) { q in
                        MistakeQuestionCard(
                            question: q,
                            moduleTitle: repository.module(forQuestionId: q.id)?.title ?? "DSE 数学",
                            onMarkMastered: {
                                progressStore.recordAnswer(questionId: q.id, isCorrect: true)
                            },
                            onAskAI: {
                                let stepsSummary = q.solutionSteps.map {
                                    "第\($0.stepNumber)步：\($0.beforeExpression) -> \($0.afterExpression)（\($0.plainExplanation)）"
                                }.joined(separator: "\n")
                                aiTutorContext = AITutorContext(
                                    title: "错题急救追问",
                                    topicName: repository.module(forQuestionId: q.id)?.title ?? "DSE 数学",
                                    problemText: q.prompt,
                                    officialStepsSummary: stepsSummary,
                                    userChosenAnswer: nil,
                                    correctAnswer: q.finalAnswer
                                )
                            }
                        )
                    }
                }
            }
            .padding(16)
        }
        .background(AppTheme.groupedBackground)
        .navigationTitle("错题急救本")
        .fullScreenCover(isPresented: $showRetryQuiz) {
            QuizSessionView(kind: .mistakeReview)
        }
        .sheet(item: $aiTutorContext) { ctx in
            AITutorSheetView(context: ctx)
        }
    }
}

private struct MistakeQuestionCard: View {
    let question: PracticeQuestion
    let moduleTitle: String
    let onMarkMastered: () -> Void
    let onAskAI: () -> Void

    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                BadgePill(text: moduleTitle, color: AppTheme.rose)
                Spacer()
                Button("移出错题本") {
                    onMarkMastered()
                }
                .font(.caption.weight(.semibold))
                .foregroundColor(AppTheme.emerald)
            }

            MathExpressionView(expression: question.prompt, fontSize: 16, weight: .bold, color: .primary)

            HStack(spacing: 10) {
                Button {
                    withAnimation { expanded.toggle() }
                } label: {
                    Label(expanded ? "收起慢动作讲解" : "看慢动作步骤讲解", systemImage: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)

                Button(action: onAskAI) {
                    Label("问 AI 老师", systemImage: "sparkles")
                        .font(.caption.weight(.bold))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.indigo)
            }

            if expanded {
                Text("正确答案：\(question.finalAnswer)")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.emerald)
                StepWalkthroughView(steps: question.solutionSteps, accentColor: AppTheme.rose, startCollapsed: false)
            }
        }
        .learnLoopCard(cornerRadius: 16)
    }
}
