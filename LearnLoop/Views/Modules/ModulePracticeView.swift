import SwiftUI

struct ModulePracticeView: View {
    let module: MathModule
    let accentColor: Color
    let onAskAI: (AITutorContext) -> Void

    @EnvironmentObject private var progressStore: UserProgressStore

    @State private var currentIndex: Int = 0
    @State private var selectedOption: Int? = nil
    @State private var hintLevel: Int = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !module.practiceQuestions.isEmpty {
                let safeIndex = min(currentIndex, module.practiceQuestions.count - 1)
                let question = module.practiceQuestions[safeIndex]

                questionProgressStrip

                questionCard(question: question)

                hintButtonsStrip(question: question)

                optionsList(question: question)

                if let chosen = selectedOption {
                    diagnosisAndSolutionBlock(question: question, chosenIndex: chosen)
                }

                bottomNavigationRow(totalCount: module.practiceQuestions.count)
            }
        }
    }

    private var questionProgressStrip: some View {
        HStack(spacing: 6) {
            ForEach(Array(module.practiceQuestions.enumerated()), id: \.element.id) { idx, q in
                let isCurrent = idx == currentIndex
                let isMastered = progressStore.isQuestionMastered(q.id)
                let isMistake = progressStore.isInMistakeNotebook(q.id)

                Button {
                    selectQuestion(at: idx)
                } label: {
                    Text("\(idx + 1)")
                        .font(.caption.weight(.bold))
                        .foregroundColor(isCurrent ? .white : .primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(dotColor(isCurrent: isCurrent, isMastered: isMastered, isMistake: isMistake))
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func dotColor(isCurrent: Bool, isMastered: Bool, isMistake: Bool) -> Color {
        if isCurrent { return accentColor }
        if isMastered { return AppTheme.emerald.opacity(0.25) }
        if isMistake { return AppTheme.rose.opacity(0.25) }
        return AppTheme.cardBackground
    }

    private func questionCard(question: PracticeQuestion) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                BadgePill(text: question.kind.label, color: accentColor)
                Spacer()
                Button {
                    progressStore.toggleMistakeBookmark(questionId: question.id)
                } label: {
                    let saved = progressStore.isInMistakeNotebook(question.id)
                    Label(saved ? "已在错题本" : "标为不懂", systemImage: saved ? "bookmark.fill" : "bookmark")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(saved ? AppTheme.rose : .secondary)
                }
                .buttonStyle(.plain)
            }

            MathExpressionView(expression: question.prompt, fontSize: 17, weight: .bold, color: .primary)
        }
        .learnLoopCard(cornerRadius: 16)
    }

    private func hintButtonsStrip(question: PracticeQuestion) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                hintButton(level: 1, title: "提示1：给思路", icon: "lightbulb")
                hintButton(level: 2, title: "提示2：列第一步", icon: "arrow.forward.circle")
                hintButton(level: 3, title: "提示3：看全步骤", icon: "list.bullet.rectangle")
            }

            if hintLevel >= 1 {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lightbulb.fill").foregroundColor(AppTheme.amber)
                    Text("思路：\(question.hint1Idea)")
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.amber.opacity(0.1)))
            }

            if hintLevel >= 2 {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "1.circle.fill").foregroundColor(AppTheme.primaryBlue)
                    MathExpressionView(expression: question.hint2FirstStep, fontSize: 14, weight: .semibold, color: .primary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.primaryBlue.opacity(0.09)))
            }

            if hintLevel >= 3 && selectedOption == nil {
                StepWalkthroughView(
                    steps: question.solutionSteps,
                    accentColor: accentColor,
                    startCollapsed: false
                )
            }
        }
    }

    private func hintButton(level: Int, title: String, icon: String) -> some View {
        let active = hintLevel >= level
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                hintLevel = max(hintLevel, level)
            }
        } label: {
            Label(title, systemImage: icon)
                .font(.caption2.weight(.bold))
                .foregroundColor(active ? .white : AppTheme.amber)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(active ? AppTheme.amber : AppTheme.amber.opacity(0.12))
                )
        }
        .buttonStyle(.plain)
    }

    private func optionsList(question: PracticeQuestion) -> some View {
        let letters = ["A", "B", "C", "D"]
        return VStack(spacing: 10) {
            ForEach(Array(question.options.enumerated()), id: \.offset) { idx, optionText in
                let isChosen = selectedOption == idx
                let isCorrect = idx == question.correctIndex
                let hasAnswered = selectedOption != nil

                Button {
                    guard selectedOption == nil else { return }
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedOption = idx
                    }
                    progressStore.recordAnswer(questionId: question.id, isCorrect: isCorrect)
                } label: {
                    HStack(spacing: 12) {
                        Text(idx < letters.count ? letters[idx] : "\(idx + 1)")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(optionBadgeFG(hasAnswered: hasAnswered, isChosen: isChosen, isCorrect: isCorrect))
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(optionBadgeBG(hasAnswered: hasAnswered, isChosen: isChosen, isCorrect: isCorrect)))

                        MathExpressionView(expression: optionText, fontSize: 16, weight: .semibold, color: .primary)
                        Spacer()

                        if hasAnswered && isCorrect {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(AppTheme.emerald)
                        } else if hasAnswered && isChosen && !isCorrect {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(AppTheme.rose)
                        }
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.cardBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(optionBorder(hasAnswered: hasAnswered, isChosen: isChosen, isCorrect: isCorrect), lineWidth: hasAnswered && (isChosen || isCorrect) ? 1.8 : 0.6)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func optionBadgeFG(hasAnswered: Bool, isChosen: Bool, isCorrect: Bool) -> Color {
        if hasAnswered && (isCorrect || isChosen) { return .white }
        return .primary
    }

    private func optionBadgeBG(hasAnswered: Bool, isChosen: Bool, isCorrect: Bool) -> Color {
        if hasAnswered && isCorrect { return AppTheme.emerald }
        if hasAnswered && isChosen && !isCorrect { return AppTheme.rose }
        return AppTheme.tertiaryBackground
    }

    private func optionBorder(hasAnswered: Bool, isChosen: Bool, isCorrect: Bool) -> Color {
        if hasAnswered && isCorrect { return AppTheme.emerald }
        if hasAnswered && isChosen && !isCorrect { return AppTheme.rose }
        return AppTheme.separator.opacity(0.3)
    }

    private func diagnosisAndSolutionBlock(question: PracticeQuestion, chosenIndex: Int) -> some View {
        let isCorrect = chosenIndex == question.correctIndex
        let diag = chosenIndex < question.wrongOptionDiagnoses.count
            ? question.wrongOptionDiagnoses[chosenIndex]
            : ""

        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Label(
                    isCorrect ? "答对了！" : "这步差一点点（已自动收进错题急救本）",
                    systemImage: isCorrect ? "checkmark.seal.fill" : "bandage.fill"
                )
                .font(.subheadline.weight(.bold))
                .foregroundColor(isCorrect ? AppTheme.emerald : AppTheme.rose)

                Text(diag)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("DSE 一句话拿分总结：\(question.dseTakeaway)")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.indigo)
                    .padding(.top, 2)
            }
            .learnLoopCard(
                cornerRadius: 16,
                borderColor: (isCorrect ? AppTheme.emerald : AppTheme.rose).opacity(0.4)
            )

            StepWalkthroughView(
                steps: question.solutionSteps,
                accentColor: accentColor,
                startCollapsed: false
            )

            Button {
                let letters = ["A", "B", "C", "D"]
                let chosenText = chosenIndex < question.options.count ? "\(letters[chosenIndex]). \(question.options[chosenIndex])" : nil
                let correctText = question.correctIndex < question.options.count ? "\(letters[question.correctIndex]). \(question.options[question.correctIndex])" : question.finalAnswer
                let stepLines = question.solutionSteps.map {
                    "第\($0.stepNumber)步：\($0.beforeExpression) -> \($0.afterExpression)（\($0.plainExplanation)）"
                }.joined(separator: "\n")

                onAskAI(
                    AITutorContext(
                        title: "练习题追问",
                        topicName: module.title,
                        problemText: question.prompt,
                        officialStepsSummary: stepLines,
                        userChosenAnswer: chosenText,
                        correctAnswer: correctText
                    )
                )
            } label: {
                Label("还是没完全懂？叫 AI 老师把这题讲透", systemImage: "sparkles")
                    .font(.subheadline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.indigo)
        }
    }

    private func bottomNavigationRow(totalCount: Int) -> some View {
        HStack(spacing: 12) {
            if currentIndex > 0 {
                Button {
                    selectQuestion(at: currentIndex - 1)
                } label: {
                    Label("上一题", systemImage: "chevron.left")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
            }

            if selectedOption != nil {
                Button("重做这一题") {
                    withAnimation {
                        selectedOption = nil
                        hintLevel = 0
                    }
                }
                .buttonStyle(.bordered)
            }

            if currentIndex < totalCount - 1 {
                Button {
                    selectQuestion(at: currentIndex + 1)
                } label: {
                    Label("下一题", systemImage: "chevron.right")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(accentColor)
            }
        }
        .padding(.top, 4)
    }

    private func selectQuestion(at index: Int) {
        withAnimation(.easeInOut(duration: 0.15)) {
            currentIndex = index
            selectedOption = nil
            hintLevel = 0
        }
    }
}
