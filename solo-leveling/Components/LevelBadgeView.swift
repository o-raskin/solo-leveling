import SwiftUI

struct LevelBadgeView: View {
    let level: Int

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.title2)
            Text("LV \(level)")
                .font(.headline.weight(.black))
            Text(rankName)
                .font(.caption2.weight(.bold))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .foregroundStyle(AppTheme.textPrimary)
        .frame(width: 86, height: 86)
        .background(AppTheme.glowGradient.opacity(0.85))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(color: AppTheme.purple.opacity(0.45), radius: 16)
    }

    private var rankName: String {
        switch level {
        case 1..<5: "E Rank"
        case 5..<10: "D Rank"
        case 10..<20: "C Rank"
        case 20..<35: "B Rank"
        case 35..<50: "A Rank"
        default: "S Rank"
        }
    }
}
