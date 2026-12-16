import SwiftUI

struct WorkedExamplesListView: View {
    let module: MathModule
    let accentColor: Color
    let onGoToPractice: () -> Void
    let onAskAI: (AITutorContext) -> Void

    @EnvironmentObject private var progressStore: UserProgressStore
    @State private var selectedIndex: Int = 0
    @State private var showDecoder: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !module.workedExamples.isEmpty {
                exampleSelectorStrip

                let safeIndex = min(selectedIndex, module.workedExamples.count - 1)
                let example = module.workedExamples[safeIndex]

                problemStatementCard(example: example)

                if !example.questionDecoder.isEmpty {
                    decoderCard(example: example)
                }

                strategyCard(example: example)

                StepWalkthroughView(
                    steps: example.steps,
                    accentColor: accentColor,
                    startCollapsed: true,
                    onFinishedAllSteps: {
                        progressStore.markExampleCompleted(example.id)
                    }
                )

                finalOutcomeCard(example: example)

                HStack(spacing: 10) {
                    Button {
                        onAskAI(buildAIContext(for: example))
                    } label: {
                        Label("AI 老师再细讲这题", systemImage: "sparkles")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.bordered)
                    .tint(AppTheme.indigo)

                    Button(action: onGoToPractice) {
                        Label("去练同类题", systemImage: "pencil.and.outline")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accentColor)
                }
            }
        }
    }

    private var exampleSelectorStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(module.workedExamples.enumerated()), id: \.element.id) { idx, ex in
                    let isSelected = idx == selectedIndex
                    let isDone = progressStore.isExampleCompleted(ex.id)
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            selectedIndex = idx
                        }
                    } label: {
                        HStack(spacing: 5) {
                            if isDone {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(isSelected ? .white : AppTheme.emerald)
                            }
                            Text("例题 \(idx + 1) \(ex.difficultyTag)")
                        }
                        .font(.caption.weight(.bold))
                        .foregroundColor(isSelected ? .white : .primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(isSelected ? accentColor : AppTheme.cardBackground)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func problemStatementCard(example: WorkedExample) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                BadgePill(text: example.difficultyTag, color: accentColor)
                Spacer()
                if progressStore.isExampleCompleted(example.id) {
                    Label("已看完", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.emerald)
                }
            }
            Text(example.title)
                .font(.headline)
            MathExpressionView(expression: example.dseStylePrompt, fontSize: 17, weight: .bold, color: .primary)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.tertiaryBackground))
        }
        .learnLoopCard(cornerRadius: 16)
    }

    private func decoderCard(example: WorkedExample) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation { showDecoder.toggle() }
            } label: {
                HStack {
                    Label("DSE 审题人话翻译（先看懂题目叫你干嘛）", systemImage: "character.book.closed.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(AppTheme.amber)
                    Spacer()
                    Image(systemName: showDecoder ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.amber)
                }
            }
            .buttonStyle(.plain)

            if showDecoder {
                ForEach(example.questionDecoder) { item in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("「\(item.examTerm)」")
                            .font(.caption.weight(.bold))
                            .foregroundColor(AppTheme.amber)
                        Text("→ \(item.plainMeaning)")
                            .font(.footnote)
                            .foregroundColor(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(AppTheme.amber.opacity(0.08)))
                }
            }
        }
        .learnLoopCard(cornerRadius: 14)
    }

    private func strategyCard(example: WorkedExample) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "map.fill")
                .foregroundColor(accentColor)
            VStack(alignment: .leading, spacing: 2) {
                Text("总路线思路")
                    .font(.caption.weight(.bold))
                    .foregroundColor(accentColor)
                Text(example.strategyOverview)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .learnLoopCard(cornerRadius: 14, borderColor: accentColor.opacity(0.3))
    }

    private func finalOutcomeCard(example: WorkedExample) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("最终答案", systemImage: "checkmark.seal.fill")
                .font(.caption.weight(.bold))
                .foregroundColor(AppTheme.emerald)
            MathExpressionView(expression: example.finalAnswer, fontSize: 18, weight: .bold, color: AppTheme.emerald)

            Divider()

            Label("DSE 阅卷给分秘诀", systemImage: "star.fill")
                .font(.caption.weight(.bold))
                .foregroundColor(AppTheme.indigo)
            Text(example.dseMarkingTip)
                .font(.footnote)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .learnLoopCard(cornerRadius: 16, borderColor: AppTheme.emerald.opacity(0.35))
    }

    private func buildAIContext(for example: WorkedExample) -> AITutorContext {
        let stepLines = example.steps.map {
            "第\($0.stepNumber)步（\($0.actionTitle)）：\($0.beforeExpression) -> \($0.afterExpression) | \($0.plainExplanation)"
        }.joined(separator: "\n")

        return AITutorContext(
            title: example.title,
            topicName: module.title,
            problemText: example.dseStylePrompt,
            officialStepsSummary: stepLines,
            userChosenAnswer: nil,
            correctAnswer: example.finalAnswer
        )
    }
}
