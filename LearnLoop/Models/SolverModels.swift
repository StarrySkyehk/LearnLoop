import Foundation

enum SolverKind: String, CaseIterable, Identifiable {
    case linear
    case quadratic
    case simultaneous
    case percentage

    var id: String { rawValue }

    var title: String {
        switch self {
        case .linear:
            return "一元一次方程"
        case .quadratic:
            return "一元二次方程"
        case .simultaneous:
            return "联立方程组"
        case .percentage:
            return "百分数盈亏折扣"
        }
    }

    var shortTitle: String {
        switch self {
        case .linear:
            return "一次方程"
        case .quadratic:
            return "二次方程"
        case .simultaneous:
            return "联立方程"
        case .percentage:
            return "盈亏折扣"
        }
    }

    var subtitle: String {
        switch self {
        case .linear:
            return "ax + b = cx + d"
        case .quadratic:
            return "ax² + bx + c = 0"
        case .simultaneous:
            return "a₁x + b₁y = c₁ 与 a₂x + b₂y = c₂"
        case .percentage:
            return "标价、折扣、成本、盈亏全自动套公式"
        }
    }
}

enum PercentageScenario: String, CaseIterable, Identifiable {
    case markedToSelling
    case sellingToMarked
    case costToSelling
    case costAndSellingToProfit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .markedToSelling:
            return "已知【标价】和【折扣%】→ 求【售价】"
        case .sellingToMarked:
            return "已知【售价】和【折扣%】→ 反推【标价】"
        case .costToSelling:
            return "已知【成本】和【盈利/亏损%】→ 求【售价】"
        case .costAndSellingToProfit:
            return "已知【成本】和【售价】→ 求【赚/赔多少%】"
        }
    }

    var input1Label: String {
        switch self {
        case .markedToSelling:
            return "标价 (Marked Price, $)"
        case .sellingToMarked:
            return "折后售价 (Selling Price, $)"
        case .costToSelling:
            return "成本 (Cost, $)"
        case .costAndSellingToProfit:
            return "成本 (Cost, $)"
        }
    }

    var input2Label: String {
        switch self {
        case .markedToSelling, .sellingToMarked:
            return "折扣百分率 (Discount %，例如 20 表示减价 20%)"
        case .costToSelling:
            return "盈亏百分率 (正数=赚%，负数=赔%，例如 25 或 -10)"
        case .costAndSellingToProfit:
            return "实际售价 (Selling Price, $)"
        }
    }
}

struct SolverResult: Hashable {
    let equationSummary: String
    let finalAnswer: String
    let dseTip: String
    let steps: [TutorialStep]
}
