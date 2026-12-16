import SwiftUI

struct ModuleListView: View {
    @EnvironmentObject private var repository: CurriculumRepository
    @EnvironmentObject private var progressStore: UserProgressStore

    @State private var searchText: String = ""
    @State private var selectedStage: StudyStage? = nil

    private var filteredModules: [MathModule] {
        repository.modules.filter { module in
            let matchesStage = selectedStage == nil || module.stage == selectedStage
            if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return matchesStage
            }
            let q = searchText.lowercased()
            let inTitle = module.title.lowercased().contains(q) || module.englishTitle.lowercased().contains(q)
            let inTerms = module.dsePaperTerms.contains { $0.lowercased().contains(q) }
            return matchesStage && (inTitle || inTerms)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    stageFilterBar

                    ForEach(filteredModules) { module in
                        NavigationLink(value: module) {
                            ModuleSummaryCard(
                                module: module,
                                progress: progressStore.moduleProgress(for: module)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(AppTheme.groupedBackground)
            .navigationTitle("专题教程（共 13 章）")
            .searchable(text: $searchText, prompt: "搜索中文或英文考点，例如 因式分解 / Indices")
            .navigationDestination(for: MathModule.self) { module in
                ModuleDetailView(module: module)
            }
        }
    }

    private var stageFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterPill(title: "全部关卡", stage: nil, color: AppTheme.primaryBlue)
                ForEach(StudyStage.allCases) { stage in
                    filterPill(
                        title: stage.shortBadge,
                        stage: stage,
                        color: AppTheme.color(named: stage.colorName)
                    )
                }
            }
        }
        .padding(.bottom, 4)
    }

    private func filterPill(title: String, stage: StudyStage?, color: Color) -> some View {
        let isSelected = selectedStage == stage
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                selectedStage = stage
            }
        } label: {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundColor(isSelected ? .white : color)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isSelected ? color : color.opacity(0.12))
                )
        }
        .buttonStyle(.plain)
    }
}

private struct ModuleSummaryCard: View {
    let module: MathModule
    let progress: Double

    var body: some View {
        let accent = AppTheme.color(named: module.accentColorName)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: module.iconName)
                    .font(.title3.weight(.bold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(accent))

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        BadgePill(text: module.stage.shortBadge, color: accent)
                        Text("约 \(module.targetMinutes) 分钟")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    Text(module.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                    Text(module.englishTitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                ProgressRingView(progress: progress, color: accent, lineWidth: 5, size: 42)
            }

            Text(module.introSummary)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)

            HStack {
                Label("\(module.lessons.count) 节概念", systemImage: "book.closed")
                Label("\(module.workedExamples.count) 个慢动作例题", systemImage: "play.rectangle")
                Label("\(module.practiceQuestions.count) 题练习", systemImage: "pencil.and.list.clipboard")
            }
            .font(.caption2.weight(.medium))
            .foregroundColor(accent)
        }
        .learnLoopCard(cornerRadius: 16)
    }
}
