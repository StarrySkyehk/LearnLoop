import SwiftUI

enum MathToken: Hashable {
    case text(String)
    case fraction(numerator: String, denominator: String)
}

enum MathExpressionParser {
    static func parseLines(_ raw: String) -> [[MathToken]] {
        raw.components(separatedBy: "\n").map { parseSingleLine($0) }
    }

    static func parseSingleLine(_ line: String) -> [MathToken] {
        var tokens: [MathToken] = []
        var remainder = line[...]

        while let startRange = remainder.range(of: "[[") {
            let prefix = String(remainder[..<startRange.lowerBound])
            if !prefix.isEmpty {
                tokens.append(.text(prefix))
            }
            let afterOpen = remainder[startRange.upperBound...]
            guard let endRange = afterOpen.range(of: "]]") else {
                tokens.append(.text(String(remainder[startRange.lowerBound...])))
                return tokens
            }
            let inner = String(afterOpen[..<endRange.lowerBound])
            if let barIdx = inner.firstIndex(of: "|") {
                let num = String(inner[..<barIdx]).trimmingCharacters(in: .whitespaces)
                let den = String(inner[inner.index(after: barIdx)...]).trimmingCharacters(in: .whitespaces)
                tokens.append(.fraction(numerator: num, denominator: den))
            } else {
                tokens.append(.text("[[\(inner)]]"))
            }
            remainder = afterOpen[endRange.upperBound...]
        }

        let tail = String(remainder)
        if !tail.isEmpty {
            tokens.append(.text(tail))
        }
        return tokens
    }
}

struct MathExpressionView: View {
    let expression: String
    var fontSize: CGFloat = 17
    var weight: Font.Weight = .semibold
    var color: Color = .primary

    var body: some View {
        let lines = MathExpressionParser.parseLines(expression)
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, tokens in
                MathTokenLineView(tokens: tokens, fontSize: fontSize, weight: weight, color: color)
            }
        }
    }
}

private struct MathTokenLineView: View {
    let tokens: [MathToken]
    let fontSize: CGFloat
    let weight: Font.Weight
    let color: Color

    var body: some View {
        // Check if line contains any fractions; if not, simple wrapping Text is cleaner for long lines.
        let hasFraction = tokens.contains { token in
            if case .fraction = token { return true }
            return false
        }

        if !hasFraction {
            Text(tokens.compactMap { token -> String? in
                if case let .text(str) = token { return str }
                return nil
            }.joined())
            .font(.system(size: fontSize, weight: weight, design: .rounded))
            .foregroundColor(color)
            .fixedSize(horizontal: false, vertical: true)
        } else {
            FlowWrapLayout(horizontalSpacing: 3, verticalSpacing: 6) {
                ForEach(Array(tokens.enumerated()), id: \.offset) { _, token in
                    switch token {
                    case let .text(str):
                        ForEach(Array(splitTextForWrapping(str).enumerated()), id: \.offset) { _, piece in
                            Text(piece)
                                .font(.system(size: fontSize, weight: weight, design: .rounded))
                                .foregroundColor(color)
                        }
                    case let .fraction(num, den):
                        StackedFractionView(
                            numerator: num,
                            denominator: den,
                            fontSize: max(fontSize - 2, 13),
                            color: color
                        )
                    }
                }
            }
        }
    }

    private func splitTextForWrapping(_ str: String) -> [String] {
        // Split around spaces while preserving readable chunks so FlowWrapLayout wraps neatly
        let parts = str.split(separator: " ", omittingEmptySubsequences: false)
        var result: [String] = []
        for (idx, part) in parts.enumerated() {
            let chunk = String(part)
            if idx < parts.count - 1 {
                result.append(chunk + " ")
            } else if !chunk.isEmpty {
                result.append(chunk)
            }
        }
        return result.isEmpty ? [str] : result
    }
}

struct StackedFractionView: View {
    let numerator: String
    let denominator: String
    let fontSize: CGFloat
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(numerator)
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .padding(.horizontal, 4)
            Rectangle()
                .fill(color.opacity(0.85))
                .frame(height: 1.4)
            Text(denominator)
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .padding(.horizontal, 4)
        }
        .fixedSize()
        .padding(.horizontal, 2)
    }
}

struct FlowWrapLayout: Layout {
    var horizontalSpacing: CGFloat = 6
    var verticalSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > maxWidth {
                currentX = 0
                currentY += rowHeight + verticalSpacing
                rowHeight = 0
            }
            totalWidth = max(totalWidth, currentX + size.width)
            currentX += size.width + horizontalSpacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: min(totalWidth, maxWidth), height: currentY + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var rows: [[(LayoutSubview, CGSize)]] = [[]]
        var currentX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > bounds.width {
                rows.append([])
                currentX = 0
            }
            rows[rows.count - 1].append((subview, size))
            currentX += size.width + horizontalSpacing
        }

        var y = bounds.minY
        for row in rows {
            let rowHeight = row.map { $0.1.height }.max() ?? 0
            var x = bounds.minX
            for (subview, size) in row {
                let itemY = y + (rowHeight - size.height) / 2.0
                subview.place(
                    at: CGPoint(x: x, y: itemY),
                    proposal: ProposedViewSize(width: size.width, height: size.height)
                )
                x += size.width + horizontalSpacing
            }
            y += rowHeight + verticalSpacing
        }
    }
}

struct MathFormulaCard: View {
    let formula: String
    var accentColor: Color = AppTheme.primaryBlue

    var body: some View {
        HStack {
            MathExpressionView(expression: formula, fontSize: 17, weight: .bold, color: .primary)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(accentColor.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(accentColor.opacity(0.28), lineWidth: 1)
        )
    }
}
