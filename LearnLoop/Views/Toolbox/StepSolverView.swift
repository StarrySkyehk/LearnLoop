import SwiftUI

struct StepSolverView: View {
    @State private var selectedKind: SolverKind = .linear

    // Linear: ax + b = cx + d
    @State private var linA: String = "3"
    @State private var linB: String = "-6"
    @State private var linC: String = "1"
    @State private var linD: String = "4"

    // Quadratic: ax² + bx + c = 0
    @State private var quadA: String = "2"
    @State private var quadB: String = "5"
    @State private var quadC: String = "-3"

    // Simultaneous: a1 x + b1 y = c1; a2 x + b2 y = c2
    @State private var simA1: String = "2"
    @State private var simB1: String = "1"
    @State private var simC1: String = "11"
    @State private var simA2: String = "3"
    @State private var simB2: String = "-1"
    @State private var simC2: String = "9"

    // Percentage
    @State private var pctScenario: PercentageScenario = .sellingToMarked
    @State private var pctVal1: String = "420"
    @State private var pctVal2: String = "30"

    @State private var currentResult: SolverResult? = nil
    @State private var aiTutorContext: AITutorContext? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("题型", selection: $selectedKind) {
                    ForEach(SolverKind.allCases) { kind in
                        Text(kind.shortTitle).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: selectedKind) { _ in
                    recompute()
                }

                inputSectionCard

                Button {
                    recompute()
                } label: {
                    Label("生成保姆级慢动作步骤", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.primaryBlue)

                if let result = currentResult {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("题目与最终答案", systemImage: "checkmark.seal.fill")
                                .font(.caption.weight(.bold))
                                .foregroundColor(AppTheme.emerald)
                            Spacer()
                            Button {
                                let stepsSummary = result.steps.map {
                                    "第\($0.stepNumber)步：\($0.beforeExpression) -> \($0.afterExpression)（\($0.plainExplanation)）"
                                }.joined(separator: "\n")
                                aiTutorContext = AITutorContext(
                                    title: selectedKind.title,
                                    topicName: selectedKind.title,
                                    problemText: result.equationSummary,
                                    officialStepsSummary: stepsSummary,
                                    userChosenAnswer: nil,
                                    correctAnswer: result.finalAnswer
                                )
                            } label: {
                                Label("让 AI 用更白话讲", systemImage: "sparkles")
                                    .font(.caption.weight(.bold))
                            }
                            .buttonStyle(.bordered)
                            .tint(AppTheme.indigo)
                        }

                        MathExpressionView(expression: result.equationSummary, fontSize: 16, weight: .semibold, color: .secondary)
                        MathExpressionView(expression: result.finalAnswer, fontSize: 19, weight: .bold, color: AppTheme.emerald)

                        Text(result.dseTip)
                            .font(.caption)
                            .foregroundColor(AppTheme.indigo)
                    }
                    .learnLoopCard(cornerRadius: 16, borderColor: AppTheme.emerald.opacity(0.35))

                    StepWalkthroughView(
                        steps: result.steps,
                        accentColor: AppTheme.primaryBlue,
                        startCollapsed: false
                    )
                }
            }
            .padding(16)
        }
        .background(AppTheme.groupedBackground)
        .navigationTitle("万能分步算题助手")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if currentResult == nil {
                recompute()
            }
        }
        .sheet(item: $aiTutorContext) { ctx in
            AITutorSheetView(context: ctx)
        }
    }

    @ViewBuilder
    private var inputSectionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(selectedKind.title)
                    .font(.headline)
                Spacer()
                Button("填经典例题") {
                    fillSample()
                    recompute()
                }
                .font(.caption.weight(.bold))
            }

            Text(selectedKind.subtitle)
                .font(.caption)
                .foregroundColor(.secondary)

            switch selectedKind {
            case .linear:
                HStack(spacing: 8) {
                    numberBox(label: "左边 a (x前)", text: $linA)
                    numberBox(label: "左边 b (常数)", text: $linB)
                }
                HStack(spacing: 8) {
                    numberBox(label: "右边 c (x前)", text: $linC)
                    numberBox(label: "右边 d (常数)", text: $linD)
                }

            case .quadratic:
                HStack(spacing: 8) {
                    numberBox(label: "a (x²前)", text: $quadA)
                    numberBox(label: "b (x前)", text: $quadB)
                    numberBox(label: "c (常数)", text: $quadC)
                }

            case .simultaneous:
                Text("方程 (1)：a₁x + b₁y = c₁")
                    .font(.caption.weight(.semibold))
                HStack(spacing: 8) {
                    numberBox(label: "a₁", text: $simA1)
                    numberBox(label: "b₁", text: $simB1)
                    numberBox(label: "c₁", text: $simC1)
                }
                Text("方程 (2)：a₂x + b₂y = c₂")
                    .font(.caption.weight(.semibold))
                HStack(spacing: 8) {
                    numberBox(label: "a₂", text: $simA2)
                    numberBox(label: "b₂", text: $simB2)
                    numberBox(label: "c₂", text: $simC2)
                }

            case .percentage:
                Picker("计算方向", selection: $pctScenario) {
                    ForEach(PercentageScenario.allCases) { sc in
                        Text(sc.title).tag(sc)
                    }
                }
                .pickerStyle(.menu)
                .onChange(of: pctScenario) { _ in
                    fillPercentageDefaults()
                    recompute()
                }

                numberBox(label: pctScenario.input1Label, text: $pctVal1)
                numberBox(label: pctScenario.input2Label, text: $pctVal2)
            }
        }
        .learnLoopCard(cornerRadius: 16)
    }

    private func numberBox(label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundColor(.secondary)
                .lineLimit(1)
            TextField("0", text: text)
                .keyboardType(.numbersAndPunctuation)
                .textFieldStyle(.roundedBorder)
        }
    }

    private func recompute() {
        switch selectedKind {
        case .linear:
            currentResult = StepByStepSolverEngine.solveLinear(
                a: parse(linA),
                b: parse(linB),
                c: parse(linC),
                d: parse(linD)
            )
        case .quadratic:
            currentResult = StepByStepSolverEngine.solveQuadratic(
                a: parse(quadA),
                b: parse(quadB),
                c: parse(quadC)
            )
        case .simultaneous:
            currentResult = StepByStepSolverEngine.solveSimultaneous(
                a1: parse(simA1),
                b1: parse(simB1),
                c1: parse(simC1),
                a2: parse(simA2),
                b2: parse(simB2),
                c2: parse(simC2)
            )
        case .percentage:
            currentResult = StepByStepSolverEngine.solvePercentage(
                scenario: pctScenario,
                value1: parse(pctVal1),
                value2: parse(pctVal2)
            )
        }
    }

    private func fillSample() {
        switch selectedKind {
        case .linear:
            linA = "5"; linB = "-7"; linC = "2"; linD = "8"
        case .quadratic:
            quadA = "1"; quadB = "-5"; quadC = "6"
        case .simultaneous:
            simA1 = "2"; simB1 = "3"; simC1 = "13"
            simA2 = "3"; simB2 = "-2"; simC2 = "0"
        case .percentage:
            fillPercentageDefaults()
        }
    }

    private func fillPercentageDefaults() {
        switch pctScenario {
        case .markedToSelling:
            pctVal1 = "600"; pctVal2 = "30"
        case .sellingToMarked:
            pctVal1 = "420"; pctVal2 = "30"
        case .costToSelling:
            pctVal1 = "400"; pctVal2 = "25"
        case .costAndSellingToProfit:
            pctVal1 = "200"; pctVal2 = "260"
        }
    }

    private func parse(_ raw: String) -> Double {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "−", with: "-")
        return Double(cleaned) ?? 0
    }
}
