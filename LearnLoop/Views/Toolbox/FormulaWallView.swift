import SwiftUI

struct FormulaWallView: View {
    @EnvironmentObject private var repository: CurriculumRepository
    @EnvironmentObject private var progressStore: UserProgressStore

    @State private var onlyBookmarked: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Toggle("只看我收藏的公式（\(progressStore.bookmarkedFormulaIds.count)）", isOn: $onlyBookmarked)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.cardBackground))

                ForEach(repository.cheatSheet.formulaGroups) { group in
                    let items = onlyBookmarked
                        ? group.formulas.filter { progressStore.isFormulaBookmarked($0.id) }
                        : group.formulas
                    if !items.isEmpty {
                        let color = AppTheme.color(named: group.colorName)
                        VStack(alignment: .leading, spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(group.title)
                                    .font(.headline)
                                Text(group.subtitle)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.top, 4)

                            ForEach(items) { item in
                                formulaCard(item: item, color: color)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(AppTheme.groupedBackground)
        .navigationTitle("DSE 必背公式墙")
    }

    private func formulaCard(item: FormulaItem, color: Color) -> some View {
        let saved = progressStore.isFormulaBookmarked(item.id)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.subheadline.weight(.bold))
                    Text(item.englishName)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                Spacer()
                BadgePill(text: item.dseFrequency, color: color)
                Button {
                    progressStore.toggleFormulaBookmark(item.id)
                } label: {
                    Image(systemName: saved ? "star.fill" : "star")
                        .foregroundColor(saved ? AppTheme.amber : .secondary)
                }
                .buttonStyle(.plain)
            }

            MathFormulaCard(formula: item.expression, accentColor: color)

            Text(item.plainMeaning)
                .font(.footnote)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                Image(systemName: "brain.head.profile")
                    .foregroundColor(AppTheme.indigo)
                    .font(.caption)
                Text("记忆口诀：\(item.memoryHook)")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.indigo)
            }
        }
        .learnLoopCard(cornerRadius: 16)
    }
}
