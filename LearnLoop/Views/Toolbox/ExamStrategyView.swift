import SwiftUI

struct ExamStrategyView: View {
    @EnvironmentObject private var repository: CurriculumRepository

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(repository.cheatSheet.examStrategies) { section in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: section.iconName)
                                .foregroundColor(AppTheme.orange)
                                .font(.headline)
                            Text(section.title)
                                .font(.headline)
                        }
                        Text(section.subtitle)
                            .font(.caption)
                            .foregroundColor(.secondary)

                        ForEach(section.points) { point in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(point.heading)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.primary)

                                Text(point.detail)
                                    .font(.footnote)
                                    .foregroundColor(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)

                                HStack(alignment: .top, spacing: 6) {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundColor(AppTheme.emerald)
                                        .font(.caption)
                                    Text(point.tipHighlight)
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(AppTheme.emerald)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.emerald.opacity(0.09)))
                            }
                            .learnLoopCard(cornerRadius: 14)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(AppTheme.groupedBackground)
        .navigationTitle("稳 2 冲 3 抢分攻略")
    }
}
