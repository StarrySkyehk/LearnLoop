import SwiftUI
import UIKit

enum AppTheme {
    static let primaryBlue = Color(red: 0.145, green: 0.388, blue: 0.922)
    static let indigo = Color(red: 0.310, green: 0.275, blue: 0.898)
    static let amber = Color(red: 0.851, green: 0.467, blue: 0.024)
    static let emerald = Color(red: 0.020, green: 0.588, blue: 0.412)
    static let rose = Color(red: 0.882, green: 0.114, blue: 0.282)
    static let teal = Color(red: 0.051, green: 0.580, blue: 0.533)
    static let purple = Color(red: 0.486, green: 0.227, blue: 0.929)
    static let orange = Color(red: 0.918, green: 0.345, blue: 0.047)

    static let groupedBackground = Color(uiColor: .systemGroupedBackground)
    static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
    static let tertiaryBackground = Color(uiColor: .tertiarySystemGroupedBackground)
    static let separator = Color(uiColor: .separator)

    static func color(named name: String) -> Color {
        switch name.lowercased() {
        case "amber":
            return amber
        case "blue":
            return primaryBlue
        case "emerald":
            return emerald
        case "indigo":
            return indigo
        case "purple":
            return purple
        case "teal":
            return teal
        case "rose":
            return rose
        case "orange":
            return orange
        default:
            return primaryBlue
        }
    }
}

struct CardStyleModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var borderColor: Color? = nil

    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AppTheme.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(borderColor ?? AppTheme.separator.opacity(0.25), lineWidth: borderColor == nil ? 0.5 : 1.2)
            )
    }
}

extension View {
    func learnLoopCard(cornerRadius: CGFloat = 16, borderColor: Color? = nil) -> some View {
        modifier(CardStyleModifier(cornerRadius: cornerRadius, borderColor: borderColor))
    }
}

struct BadgePill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(color.opacity(0.13))
            )
    }
}

struct ProgressRingView: View {
    let progress: Double
    let color: Color
    var lineWidth: CGFloat = 6
    var size: CGFloat = 46

    var body: some View {
        let clamped = min(max(progress, 0), 1)
        ZStack {
            Circle()
                .stroke(color.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: clamped)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int((clamped * 100).rounded()))%")
                .font(.system(size: size * 0.25, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
        }
        .frame(width: size, height: size)
    }
}
