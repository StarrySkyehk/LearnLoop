import SwiftUI

struct CalculatorKeycapView: View {
    let sequence: [String]

    var body: some View {
        FlowWrapLayout(horizontalSpacing: 6, verticalSpacing: 8) {
            ForEach(Array(sequence.enumerated()), id: \.offset) { _, key in
                Text(key)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(keyForeground(for: key))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(keyBackground(for: key))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(Color.primary.opacity(0.15), lineWidth: 1)
                    )
            }
        }
    }

    private func keyBackground(for key: String) -> Color {
        let upper = key.uppercased()
        if upper == "SHIFT" {
            return AppTheme.amber.opacity(0.22)
        } else if upper == "MODE" || upper == "PROG" || upper == "CLR" {
            return AppTheme.indigo.opacity(0.18)
        } else if upper == "=" {
            return AppTheme.primaryBlue
        }
        return AppTheme.tertiaryBackground
    }

    private func keyForeground(for key: String) -> Color {
        if key == "=" {
            return .white
        }
        let upper = key.uppercased()
        if upper == "SHIFT" {
            return AppTheme.amber
        } else if upper == "MODE" || upper == "PROG" || upper == "CLR" {
            return AppTheme.indigo
        }
        return .primary
    }
}
