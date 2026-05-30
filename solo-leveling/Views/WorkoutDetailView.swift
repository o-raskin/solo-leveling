import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    let workout: Workout

    @State private var completionResult: WorkoutCompletion?
    @State private var showCompletionAlert = false

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        DifficultyPill(difficulty: workout.difficulty)
                        Spacer()
                        Label("\(workout.estimatedDurationMinutes)m", systemImage: "clock")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Text(workout.title)
                        .font(.largeTitle.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(workout.workoutDescription)
                        .font(.body)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .shadowFitCard()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Quest Rewards")
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    HStack {
                        StatCardView(title: "Experience", value: "+\(workout.xpReward)", icon: "bolt.fill", tint: AppTheme.blue)
                        StatCardView(title: "Tokens", value: "+\(workout.bonusTokenReward)", icon: "hexagon.fill", tint: AppTheme.warning)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Target Groups")
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    FlowLayout(items: workout.muscleGroups)
                }
                .shadowFitCard()

                PrimaryActionButton(title: "Complete Quest", systemImage: "checkmark.seal.fill") {
                    completeWorkout()
                }
                .disabled(profile == nil)
            }
            .padding()
        }
        .navigationTitle("Quest Detail")
        .navigationBarTitleDisplayMode(.inline)
        .shadowFitBackground()
        .alert("Quest Completed", isPresented: $showCompletionAlert) {
            Button("Claim", role: .cancel) {
                HapticFeedback.strongImpact()
            }
        } message: {
            if let completionResult {
                Text("+\(completionResult.xpEarned) XP\n+\(completionResult.bonusTokensEarned) Token")
            }
        }
    }

    private func completeWorkout() {
        guard let profile else { return }
        let completedAt = Date.now
        ProgressionService.addWorkoutRewards(to: profile, xp: workout.xpReward, tokens: workout.bonusTokenReward, completedAt: completedAt)
        let completion = WorkoutCompletion(
            workout: workout,
            workoutTitle: workout.title,
            completedAt: completedAt,
            xpEarned: workout.xpReward,
            bonusTokensEarned: workout.bonusTokenReward
        )
        modelContext.insert(completion)
        completionResult = completion
        showCompletionAlert = true
    }
}

struct FlowLayout: View {
    let items: [String]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                Text(item)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.cyan)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(AppTheme.cyan.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
    }
}
