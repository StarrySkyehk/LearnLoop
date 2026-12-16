import SwiftUI

struct ConceptTutorialView: View {
    let module: MathModule
    let accentColor: Color
    let onGoToExamples: () -> Void
    let onAskAI: (AITutorContext) -> Void

    @EnvironmentObject private var progressStore: UserProgressStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(module.lessons.enumerated()), id: \.element.id) { index, lesson in
                ConceptLessonCard(
                    lesson: lesson,
                    index: index + 1,
                    accentColor: accentColor,
                    isCompleted: progressStore.isLessonCompleted(lesson.id),
                    onToggleComplete: {
                        progressStore.toggleLessonCompleted(lesson.id)
                    },
                    onAskAI: {
                        onAskAI(
                            AITutorContext(
                                title: lesson.title,
                                topicName: module.title,
                                problemText: "\(lesson.plainAnalogy)\n\n核心公式：\(lesson.coreFormula ?? "无")",
                                officialStepsSummary: lesson.miniDemo.joined(separator: "\n"),
                                userChosenAnswer: nil,
                                correctAnswer: nil
                            )
                        )
                    }
                )
            }

            calculatorTipCard

            examCheatNotesCard

            Button(action: onGoToExamples) {
                Label("教程看完了 → 去看慢动作例题", systemImage: "arrow.right.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(accentColor)
            .padding(.top, 4)
        }
    }

    private var calculatorTipCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(module.calculatorTip.title, systemImage: "number.square.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.indigo)
                Spacer()
                BadgePill(text: "Casio 秘技", color: AppTheme.indigo)
            }

            Text(module.calculatorTip.scenario)
                .font(.caption)
                .foregroundColor(.secondary)

            CalculatorKeycapView(sequence: module.calculatorTip.buttonSequence)

            Text(module.calculatorTip.readingGuide)
                .font(.footnote)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundColor(AppTheme.amber)
                    .font(.caption)
                Text(module.calculatorTip.warningNote)
                    .font(.caption)
                    .foregroundColor(.primary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.amber.opacity(0.1)))
        }
        .learnLoopCard(cornerRadius: 16, borderColor: AppTheme.indigo.opacity(0.3))
    }

    private var examCheatNotesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("考场保命口诀总结", systemImage: "bookmark.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(AppTheme.emerald)

            ForEach(Array(module.examCheatNotes.enumerated()), id: \.offset) { idx, note in
                HStack(alignment: .top, spacing: 8) {
                    Text("\(idx + 1).")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.emerald)
                    MathExpressionView(expression: note, fontSize: 14, weight: .medium, color: .primary)
                }
            }
        }
        .learnLoopCard(cornerRadius: 16)
    }
}

private struct ConceptLessonCard: View {
    let lesson: ConceptLesson
    let index: Int
    let accentColor: Color
    let isCompleted: Bool
    let onToggleComplete: () -> Void
    let onAskAI: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Text(lesson.title)
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
                if isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppTheme.emerald)
                        .font(.title3)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Label("用人话打比方", systemImage: "bubble.left.fill")
                    .font(.caption.weight(.bold))
                    .foregroundColor(accentColor)
                Text(lesson.plainAnalogy)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let formula = lesson.coreFormula, !formula.isEmpty {
                MathFormulaCard(formula: formula, accentColor: accentColor)
            }

            Text(lesson.symbolExplanation)
                .font(.footnote)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 6) {
                Text("手把手看 3 秒小例子")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.secondary)

                ForEach(Array(lesson.miniDemo.enumerated()), id: \.offset) { _, demo in
                    HStack(alignment: .top, spacing: 6) {
                        Text("•")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(accentColor)
                        MathExpressionView(expression: demo, fontSize: 14, weight: .medium, color: .primary)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.tertiaryBackground))

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.octagon.fill")
                    .foregroundColor(AppTheme.rose)
                VStack(alignment: .leading, spacing: 2) {
                    Text("零基础防坑警报")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.rose)
                    Text(lesson.dumbMistakeWarning)
                        .font(.caption)
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.rose.opacity(0.09)))

            HStack(spacing: 10) {
                Button(action: onToggleComplete) {
                    Label(
                        isCompleted ? "已看懂（点此取消）" : "我看懂这一课了",
                        systemImage: isCompleted ? "checkmark.circle.fill" : "circle"
                    )
                    .font(.caption.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(isCompleted ? AppTheme.emerald : accentColor)

                Button(action: onAskAI) {
                    Label("问 AI 老师", systemImage: "sparkles")
                        .font(.caption.weight(.bold))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 10)
                }
                .buttonStyle(.bordered)
                .tint(AppTheme.indigo)
            }
        }
        .learnLoopCard(cornerRadius: 16)
    }
}
