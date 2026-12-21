import SwiftUI

struct AIMessageContentView: View {
    let rawContent: String
    var textColor: Color = .primary
    var isStreaming: Bool = false

    var body: some View {
        let formatted = AIMathTextFormatter.format(rawContent)
        let lines = formatted.components(separatedBy: "\n")

        VStack(alignment: .leading, spacing: 6) {
            if formatted.isEmpty && isStreaming {
                HStack(spacing: 4) {
                    Text("AI 老师正在思考")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    StreamingCursorView(color: AppTheme.primaryBlue)
                }
            } else {
                ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                    let isLastLine = (index == lines.count - 1)
                    renderLine(line, appendCursor: isStreaming && isLastLine)
                }
            }
        }
        .textSelection(.enabled)
    }

    @ViewBuilder
    private func renderLine(_ line: String, appendCursor: Bool) -> some View {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty {
            Spacer().frame(height: 2)
        } else if trimmed == "---" || trimmed == "***" || trimmed == "___" {
            Divider().padding(.vertical, 2)
        } else if let headingText = extractHeading(trimmed) {
            HStack(spacing: 4) {
                richTextLine(headingText, fontSize: 16, weight: .bold)
                if appendCursor {
                    StreamingCursorView(color: AppTheme.primaryBlue)
                }
            }
            .padding(.top, 2)
        } else if trimmed.contains("[[") && trimmed.contains("]]") {
            HStack(alignment: .center, spacing: 4) {
                MathExpressionView(
                    expression: stripBoldMarkers(line),
                    fontSize: 15,
                    weight: .semibold,
                    color: textColor
                )
                if appendCursor {
                    StreamingCursorView(color: AppTheme.primaryBlue)
                }
            }
            .padding(.vertical, 2)
        } else {
            if appendCursor {
                HStack(alignment: .bottom, spacing: 2) {
                    richTextLine(line, fontSize: 15, weight: .regular)
                    StreamingCursorView(color: AppTheme.primaryBlue)
                }
            } else {
                richTextLine(line, fontSize: 15, weight: .regular)
            }
        }
    }

    private func extractHeading(_ trimmed: String) -> String? {
        for prefix in ["#### ", "### ", "## ", "# "] {
            if trimmed.hasPrefix(prefix) {
                return String(trimmed.dropFirst(prefix.count))
            }
        }
        return nil
    }

    private func stripBoldMarkers(_ text: String) -> String {
        text.replacingOccurrences(of: "**", with: "")
    }

    private func richTextLine(_ line: String, fontSize: CGFloat, weight: Font.Weight) -> some View {
        let parsed = buildInlineAttributedString(line, fontSize: fontSize, weight: weight)
        return Text(parsed)
            .font(.system(size: fontSize, weight: weight))
            .foregroundColor(textColor)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func buildInlineAttributedString(_ line: String, fontSize: CGFloat, weight: Font.Weight) -> AttributedString {
        // Parse `**bold**` and `` `code` `` segments safely without breaking math symbols.
        var output = AttributedString()
        var idx = line.startIndex

        while idx < line.endIndex {
            if line[idx...].hasPrefix("**") {
                let contentStart = line.index(idx, offsetBy: 2)
                if let endRange = line[contentStart...].range(of: "**") {
                    var boldPart = AttributedString(String(line[contentStart..<endRange.lowerBound]))
                    boldPart.font = .system(size: fontSize, weight: .bold)
                    output.append(boldPart)
                    idx = endRange.upperBound
                    continue
                }
            }
            if line[idx] == "`" {
                let contentStart = line.index(after: idx)
                if let endIdx = line[contentStart...].firstIndex(of: "`") {
                    var codePart = AttributedString(String(line[contentStart..<endIdx]))
                    codePart.font = .system(size: max(fontSize - 1, 13), weight: .semibold, design: .rounded)
                    codePart.backgroundColor = AppTheme.primaryBlue.opacity(0.09)
                    output.append(codePart)
                    idx = line.index(after: endIdx)
                    continue
                }
            }
            let nextSpecial = findNextMarker(in: line, from: idx)
            var plain = AttributedString(String(line[idx..<nextSpecial]))
            plain.font = .system(size: fontSize, weight: weight)
            output.append(plain)
            idx = nextSpecial
        }
        return output
    }

    private func findNextMarker(in line: String, from start: String.Index) -> String.Index {
        var cursor = line.index(after: start)
        while cursor < line.endIndex {
            if line[cursor] == "`" || line[cursor...].hasPrefix("**") {
                return cursor
            }
            cursor = line.index(after: cursor)
        }
        return line.endIndex
    }
}

private struct StreamingCursorView: View {
    let color: Color
    @State private var visible = true

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(width: 6, height: 15)
            .cornerRadius(1.5)
            .opacity(visible ? 1.0 : 0.15)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.48).repeatForever(autoreverses: true)) {
                    visible = false
                }
            }
    }
}
