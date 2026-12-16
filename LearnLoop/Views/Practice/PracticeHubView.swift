import SwiftUI

enum QuizSessionKind: Identifiable, Hashable {
    case dailyDrill
    case mockExam
    case mistakeReview

    var id: String {
        switch self {
        case .dailyDrill: return "dailyDrill"
        case .mockExam: return "mockExam"
        case .mistakeReview: return "mistakeReview"
        }
    }

    var title: String {
        switch self {
        case .dailyDrill: return "每日 5 题保命练"
        case .mockExam: return "DSE 稳 2 冲 3 模拟小测 (10题)"
        case .mistakeReview: return "错题急救重练"
        }
    }
}

struct PracticeHubView: View {
    @EnvironmentObject private var repository: CurriculumRepository
    @EnvironmentObject private var progressStore: UserProgressStore

    @State private var activeQuiz: QuizSessionKind? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    statsSummaryRow

                    Button {
                        activeQuiz = .dailyDrill
                    } label: {
                        practiceModeCard(
                            title: "每日 5 题保命练",
                            subtitle: "优先挑你还没掌握的基础题，全程开着 3 级提示和慢动作解析",
                            badge: "零压力模式",
                            icon: "bolt.heart.fill",
                            color: AppTheme.primaryBlue
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        activeQuiz = .mockExam
                    } label: {
                        practiceModeCard(
                            title: "DSE 稳 2 冲 3 模拟小测（10题）",
                            subtitle: "混合第 1～12 章必考题型，交卷后自动算估计等级 + 全套步步讲解",
                            badge: "检验实力",
                            icon: "doc.text.magnifyingglass",
                            color: AppTheme.indigo
                        )
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        MistakeNotebookView()
                    } label: {
                        practiceModeCard(
                            title: "错题急救本（\(progressStore.mistakeQuestionIds.count) 题待消灭）",
                            subtitle: "所有做错或标记「没看懂」的题目全收在这里，重做答对就自动毕业",
                            badge: progressStore.mistakeQuestionIds.isEmpty ? "已清空" : "优先复习",
                            icon: "bandage.fill",
                            color: progressStore.mistakeQuestionIds.isEmpty ? AppTheme.emerald : AppTheme.rose
                        )
                    }
                    .buttonStyle(.plain)

                    if !progressStore.mockExamHistory.isEmpty {
                        recentMockHistorySection
                    }
                }
                .padding(16)
            }
            .background(AppTheme.groupedBackground)
            .navigationTitle("刷题与错题急救")
            .fullScreenCover(item: $activeQuiz) { kind in
                QuizSessionView(kind: kind)
            }
        }
    }

    private var statsSummaryRow: some View {
        HStack(spacing: 10) {
            statBox(
                value: "\(progressStore.masteredQuestionIds.count)",
                label: "已掌握题目",
                color: AppTheme.emerald
            )
            statBox(
                value: "\(progressStore.mistakeQuestionIds.count)",
                label: "待消灭错题",
                color: AppTheme.rose
            )
            statBox(
                value: "\(repository.allQuestions.count)",
                label: "题库总题数",
                color: AppTheme.primaryBlue
            )
        }
    }

    private func statBox(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundColor(color)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .learnLoopCard(cornerRadius: 14)
    }

    private func practiceModeCard(
        title: String,
        subtitle: String,
        badge: String,
        icon: String,
        color: Color
    ) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2.weight(.bold))
                .foregroundColor(.white)
                .frame(width: 50, height: 50)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(color))

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    BadgePill(text: badge, color: color)
                }
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.leading)
            }
        }
        .learnLoopCard(cornerRadius: 16)
    }

    private var recentMockHistorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("最近模拟小测成绩")
                .font(.headline)
                .padding(.top, 6)

            ForEach(progressStore.mockExamHistory.prefix(5)) { record in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(record.score) / \(record.total) 题正确（\(record.percentage)%）")
                            .font(.subheadline.weight(.bold))
                        Text(record.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    BadgePill(
                        text: record.percentage >= 70 ? "冲 3 水平" : (record.percentage >= 50 ? "稳 2 水平" : "继续打地基"),
                        color: record.percentage >= 70 ? AppTheme.emerald : (record.percentage >= 50 ? AppTheme.primaryBlue : AppTheme.amber)
                    )
                }
                .learnLoopCard(cornerRadius: 12)
            }
        }
    }
}
