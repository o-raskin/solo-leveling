import SwiftUI

struct XPProgressBar: View {
    let currentXP: Int
    let neededXP: Int

    private var progress: Double {
        guard neededXP > 0 else { return 0 }
        return min(Double(currentXP) / Double(neededXP), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.10))
                    Capsule()
                        .fill(AppTheme.glowGradient)
                        .frame(width: max(proxy.size.width * progress, 8))
                        .shadow(color: AppTheme.blue.opacity(0.6), radius: 8)
                }
            }
            .frame(height: 12)

            Text("\(currentXP) / \(neededXP) XP")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}
