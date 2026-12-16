import SwiftUI

enum ModuleStudyTab: Int, CaseIterable, Identifiable {
    case tutorial = 0
    case examples = 1
    case practice = 2

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .tutorial:
            return "1. 零基础教程"
        case .examples:
            return "2. 慢动作例题"
        case .practice:
            return "3. 保姆级练习"
        }
    }
}

struct ModuleDetailView: View {
    let module: MathModule

    @EnvironmentObject private var progressStore: UserProgressStore
    @State private var activeTab: ModuleStudyTab = .tutorial
    @State private var aiTutorContext: AITutorContext? = nil

    var body: some View {
        let accent = AppTheme.color(named: module.accentColorName)

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerCard(accent: accent)

                Picker("学习模式", selection: $activeTab) {
                    ForEach(ModuleStudyTab.allCases) { tab in
                        Text(tab.title).tag(tab)
                    }
                }
                .pickerStyle(.segmented)

                switch activeTab {
                case .tutorial:
                    ConceptTutorialView(
                        module: module,
                        accentColor: accent,
                        onGoToExamples: {
                            withAnimation { activeTab = .examples }
                        },
                        onAskAI: { ctx in
                            aiTutorContext = ctx
                        }
                    )
                case .examples:
                    WorkedExamplesListView(
                        module: module,
                        accentColor: accent,
                        onGoToPractice: {
                            withAnimation { activeTab = .practice }
                        },
                        onAskAI: { ctx in
                            aiTutorContext = ctx
                        }
                    )
                case .practice:
                    ModulePracticeView(
                        module: module,
                        accentColor: accent,
                        onAskAI: { ctx in
                            aiTutorContext = ctx
                        }
                    )
                }
            }
            .padding(16)
        }
        .background(AppTheme.groupedBackground)
        .navigationTitle("第 \(module.order) 章")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    aiTutorContext = AITutorContext(
                        title: module.title,
                        topicName: module.title,
                        problemText: module.introSummary,
                        officialStepsSummary: module.examCheatNotes.joined(separator: "\n"),
                        userChosenAnswer: nil,
                        correctAnswer: nil
                    )
                } label: {
                    Label("问 AI", systemImage: "sparkles")
                }
            }
        }
        .sheet(item: $aiTutorContext) { ctx in
            AITutorSheetView(context: ctx)
        }
    }

    private func headerCard(accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                BadgePill(text: module.dseWeight, color: accent)
                Spacer()
                Text("\(Int((progressStore.moduleProgress(for: module) * 100).rounded()))% 完成")
                    .font(.caption.weight(.bold))
                    .foregroundColor(accent)
            }

            Text(module.title)
                .font(.title3.weight(.bold))
                .foregroundColor(.primary)

            Text(module.englishTitle)
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary)

            FlowWrapLayout(horizontalSpacing: 6, verticalSpacing: 6) {
                ForEach(module.dsePaperTerms, id: \.self) { term in
                    Text(term)
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(AppTheme.tertiaryBackground))
                }
            }

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "hand.thumbsup.fill")
                    .foregroundColor(AppTheme.emerald)
                    .font(.caption)
                Text(module.prerequisiteNote)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.emerald.opacity(0.08)))
        }
        .learnLoopCard(cornerRadius: 16)
    }
}
