import SwiftUI

struct WorkoutCardView: View {
    let workout: Workout

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(workout.title)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(workout.muscleGroups.joined(separator: " • "))
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(2)
                }
                Spacer()
                DifficultyPill(difficulty: workout.difficulty)
            }

            HStack(spacing: 14) {
                Label("\(workout.estimatedDurationMinutes)m", systemImage: "clock")
                Label("+\(workout.xpReward) XP", systemImage: "bolt.fill")
                Label("+\(workout.bonusTokenReward)", systemImage: "hexagon.fill")
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(AppTheme.textSecondary)
        }
        .shadowFitCard()
    }
}

struct DifficultyPill: View {
    let difficulty: String

    var body: some View {
        Text(difficulty.uppercased())
            .font(.caption2.weight(.black))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(tint.opacity(0.9))
            .clipShape(Capsule())
    }

    private var tint: Color {
        switch difficulty.lowercased() {
        case "easy": AppTheme.cyan
        case "medium": AppTheme.blue
        case "hard": AppTheme.purple
        default: AppTheme.warning
        }
    }
}
