import SwiftUI

struct StepWalkthroughView: View {
    let steps: [TutorialStep]
    var accentColor: Color = AppTheme.primaryBlue
    var startCollapsed: Bool = true
    var onFinishedAllSteps: (() -> Void)? = nil

    @State private var revealedCount: Int = 1
    @State private var expandedBasicNoteIds: Set<String> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !steps.isEmpty {
                HStack {
                    Label(
                        "慢动作拆解：已显示 \(min(revealedCount, steps.count)) / \(steps.count) 步",
                        systemImage: "figure.walk"
                    )
                    .font(.caption.weight(.semibold))
                    .foregroundColor(accentColor)

                    Spacer()

                    if revealedCount < steps.count {
                        Button("展开全部") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                revealedCount = steps.count
                            }
                            onFinishedAllSteps?()
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundColor(accentColor)
                    } else if steps.count > 1 && startCollapsed {
                        Button("收起逐步看") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                revealedCount = 1
                            }
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)
                    }
                }

                let visibleSteps = startCollapsed ? Array(steps.prefix(revealedCount)) : steps
                ForEach(visibleSteps) { step in
                    StepCardItemView(
                        step: step,
                        accentColor: accentColor,
                        isBasicNoteExpanded: expandedBasicNoteIds.contains(step.id),
                        onToggleBasicNote: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                if expandedBasicNoteIds.contains(step.id) {
                                    expandedBasicNoteIds.remove(step.id)
                                } else {
                                    expandedBasicNoteIds.insert(step.id)
                                }
                            }
                        }
                    )
                }

                if startCollapsed && steps.count > 1 {
                    HStack(spacing: 10) {
                        if revealedCount > 1 {
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    revealedCount = max(1, revealedCount - 1)
                                }
                            } label: {
                                Label("上一步", systemImage: "arrow.uturn.backward")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.bordered)
                        }

                        if revealedCount < steps.count {
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    revealedCount = min(steps.count, revealedCount + 1)
                                    if revealedCount == steps.count {
                                        onFinishedAllSteps?()
                                    }
                                }
                            } label: {
                                Label("下一步（看慢动作）", systemImage: "arrow.down.circle.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(accentColor)
                        }
                    }
                    .padding(.top, 4)
                }
            }
        }
        .onAppear {
            revealedCount = startCollapsed ? 1 : max(steps.count, 1)
            if !startCollapsed {
                onFinishedAllSteps?()
            }
        }
        .onChange(of: steps.map(\.id)) { _ in
            revealedCount = startCollapsed ? 1 : max(steps.count, 1)
            expandedBasicNoteIds = []
        }
    }
}

private struct StepCardItemView: View {
    let step: TutorialStep
    let accentColor: Color
    let isBasicNoteExpanded: Bool
    let onToggleBasicNote: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                Text("第 \(step.stepNumber) 步")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(accentColor))

                Text(step.actionTitle)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
            }

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("原本式子")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.secondary)
                    MathExpressionView(expression: step.beforeExpression, fontSize: 15, weight: .medium, color: .secondary)
                }

                HStack(spacing: 6) {
                    Image(systemName: "arrow.down")
                        .font(.caption.weight(.bold))
                        .foregroundColor(accentColor)
                    Text(step.operationBadge)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(accentColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(accentColor.opacity(0.12)))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("变成这样")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(accentColor)
                    MathExpressionView(expression: step.afterExpression, fontSize: 17, weight: .bold, color: .primary)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppTheme.tertiaryBackground)
            )

            Text(step.plainExplanation)
                .font(.subheadline)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: onToggleBasicNote) {
                HStack(spacing: 6) {
                    Image(systemName: isBasicNoteExpanded ? "chevron.up.circle.fill" : "questionmark.circle.fill")
                    Text(isBasicNoteExpanded ? "收起超基础拆解" : "没看懂这一步？点我用人话更细讲")
                    Spacer()
                }
                .font(.caption.weight(.semibold))
                .foregroundColor(AppTheme.indigo)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(AppTheme.indigo.opacity(0.09))
                )
            }
            .buttonStyle(.plain)

            if isBasicNoteExpanded {
                VStack(alignment: .leading, spacing: 4) {
                    Label("保姆级补课说明", systemImage: "lightbulb.fill")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.indigo)
                    Text(step.ultraBasicNote)
                        .font(.footnote)
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(AppTheme.indigo.opacity(0.06))
                )
            }

            if let pitfall = step.pitfallAlert, !pitfall.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(AppTheme.rose)
                        .font(.subheadline)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("防踩坑警报")
                            .font(.caption.weight(.bold))
                            .foregroundColor(AppTheme.rose)
                        Text(pitfall)
                            .font(.caption)
                            .foregroundColor(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(AppTheme.rose.opacity(0.09))
                )
            }
        }
        .learnLoopCard(cornerRadius: 14)
    }
}
