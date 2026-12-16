import SwiftUI

struct RoadmapView: View {
    @EnvironmentObject private var repository: CurriculumRepository
    @EnvironmentObject private var progressStore: UserProgressStore

    @State private var selectedModule: MathModule? = nil
    @State private var showGeneralAITutor: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    heroReadinessCard

                    if let nextModule = progressStore.nextRecommendedModule(from: repository.modules) {
                        nextStepCTACard(module: nextModule)
                    }

                    quickAITutorCard

                    ForEach(StudyStage.allCases) { stage in
                        stageSection(stage: stage)
                    }
                }
                .padding(16)
            }
            .background(AppTheme.groupedBackground)
            .navigationTitle("LearnLoop DSE 数学")
            .navigationDestination(item: $selectedModule) { module in
                ModuleDetailView(module: module)
            }
            .sheet(isPresented: $showGeneralAITutor) {
                AITutorSheetView(context: .general)
            }
        }
    }

    private var heroReadinessCard: some View {
        let overall = progressStore.overallProgress(modules: repository.modules)
        let levelText = progressStore.estimatedDSELevel(modules: repository.modules)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                ProgressRingView(progress: overall, color: .white, lineWidth: 7, size: 68)

                VStack(alignment: .leading, spacing: 6) {
                    Text("HKDSE 数学（稳 2 冲 3）")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white.opacity(0.88))

                    Text(levelText)
                        .font(.title3.weight(.bold))
                        .foregroundColor(.white)

                    HStack(spacing: 10) {
                        Label("已掌握 \(progressStore.masteredQuestionIds.count) 题", systemImage: "checkmark.seal.fill")
                        Label("坚持 \(max(progressStore.streakDays, 1)) 天", systemImage: "flame.fill")
                    }
                    .font(.caption.weight(.medium))
                    .foregroundColor(.white.opacity(0.92))
                }
                Spacer()
            }

            HStack(spacing: 8) {
                stageMiniStat(stage: .zeroBase, label: "零基础")
                stageMiniStat(stage: .secureTwo, label: "稳2核心")
                stageMiniStat(stage: .pushThree, label: "冲3提分")
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [AppTheme.indigo, AppTheme.primaryBlue],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
    }

    private func stageMiniStat(stage: StudyStage, label: String) -> some View {
        let pct = Int((progressStore.stageProgress(for: stage, modules: repository.modules) * 100).rounded())
        return VStack(spacing: 3) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundColor(.white.opacity(0.85))
            Text("\(pct)%")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.16))
        )
    }

    private func nextStepCTACard(module: MathModule) -> some View {
        let color = AppTheme.color(named: module.accentColorName)
        return Button {
            selectedModule = module
        } label: {
            HStack(spacing: 14) {
                Image(systemName: module.iconName)
                    .font(.title2.weight(.bold))
                    .foregroundColor(.white)
                    .frame(width: 48, height: 48)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(color))

                VStack(alignment: .leading, spacing: 4) {
                    Text("不知道从哪开始？点这里学下一关")
                        .font(.caption.weight(.bold))
                        .foregroundColor(color)
                    Text(module.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                    Text(module.dseWeight)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title3)
                    .foregroundColor(color)
            }
            .learnLoopCard(cornerRadius: 16, borderColor: color.opacity(0.4))
        }
        .buttonStyle(.plain)
    }

    private var quickAITutorCard: some View {
        Button {
            showGeneralAITutor = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.title3.weight(.bold))
                    .foregroundColor(AppTheme.indigo)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(AppTheme.indigo.opacity(0.12)))

                VStack(alignment: .leading, spacing: 2) {
                    Text("遇到看不懂的题目？随时问 AI 数学老师")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.primary)
                    Text("支持接自己的 API，用最白话的方式拆到你懂为止")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.indigo)
            }
            .learnLoopCard(cornerRadius: 14)
        }
        .buttonStyle(.plain)
    }

    private func stageSection(stage: StudyStage) -> some View {
        let stageModules = repository.modules(in: stage)
        let stageColor = AppTheme.color(named: stage.colorName)

        return VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(stage.title)
                        .font(.headline.weight(.bold))
                    Spacer()
                    BadgePill(text: "\(stageModules.count) 个专题", color: stageColor)
                }
                Text(stage.subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 4)

            ForEach(stageModules) { module in
                Button {
                    selectedModule = module
                } label: {
                    RoadmapModuleRow(module: module, progress: progressStore.moduleProgress(for: module))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct RoadmapModuleRow: View {
    let module: MathModule
    let progress: Double

    var body: some View {
        let accent = AppTheme.color(named: module.accentColorName)
        HStack(spacing: 12) {
            Image(systemName: module.iconName)
                .font(.headline.weight(.bold))
                .foregroundColor(accent)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(accent.opacity(0.12)))

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("第 \(module.order) 章")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(accent)
                    Text(module.dseWeight)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Text(module.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)

                ProgressView(value: progress)
                    .tint(accent)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(Int((progress * 100).rounded()))%")
                    .font(.caption.weight(.bold))
                    .foregroundColor(progress >= 0.99 ? AppTheme.emerald : .secondary)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
            }
        }
        .learnLoopCard(cornerRadius: 14)
    }
}
