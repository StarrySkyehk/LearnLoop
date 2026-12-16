import SwiftUI

struct CalculatorGuideView: View {
    @EnvironmentObject private var repository: CurriculumRepository

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "number.square.fill")
                        .font(.title2.weight(.bold))
                        .foregroundColor(AppTheme.indigo)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Casio fx-50FH II / fx-3650P II 考场外挂按键大全")
                            .font(.subheadline.weight(.bold))
                        Text("零基础一定要带一台有 HKEA 准考标签的 Casio 计算器，下面这 8 招能在考场直接帮你救回 15 分以上！")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .learnLoopCard(cornerRadius: 16, borderColor: AppTheme.indigo.opacity(0.3))

                ForEach(repository.cheatSheet.calculatorGuides) { guide in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(guide.title)
                                .font(.headline)
                            Spacer()
                            BadgePill(text: guide.badge, color: AppTheme.teal)
                        }

                        Text(guide.whenToUse)
                            .font(.caption)
                            .foregroundColor(.secondary)

                        CalculatorKeycapView(sequence: guide.buttonSequence)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("例子：\(guide.exampleInput)")
                                .font(.caption.weight(.semibold))
                            Text("屏幕显示：\(guide.expectedOutput)")
                                .font(.caption.weight(.bold))
                                .foregroundColor(AppTheme.emerald)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.tertiaryBackground))

                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(AppTheme.amber)
                                .font(.caption)
                            Text(guide.warningNote)
                                .font(.caption)
                                .foregroundColor(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.amber.opacity(0.1)))
                    }
                    .learnLoopCard(cornerRadius: 16)
                }
            }
            .padding(16)
        }
        .background(AppTheme.groupedBackground)
        .navigationTitle("计算器保姆图解")
    }
}
