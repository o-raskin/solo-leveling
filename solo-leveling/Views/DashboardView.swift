import SwiftUI
import SwiftData

struct DashboardView: View {
    @Binding var selectedTab: Int
    @Query private var profiles: [UserProfile]
    @Query(sort: \WorkoutCompletion.completedAt, order: .reverse) private var completions: [WorkoutCompletion]
    @Query(sort: \FoodEntry.createdAt, order: .reverse) private var foodEntries: [FoodEntry]
    @Query private var goals: [NutritionGoal]

    private var profile: UserProfile? { profiles.first }
    private var goal: NutritionGoal { goals.first ?? NutritionGoal() }
    private var todayCompletions: [WorkoutCompletion] { completions.filter { Calendar.current.isDateInToday($0.completedAt) } }
    private var totals: NutritionTotals { NutritionService.totals(for: foodEntries) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    if let profile {
                        progressionCard(profile)
                        statsGrid(profile)
                        actionRow
                        nutritionSnapshot
                        recentCompletions
                    } else {
                        EmptyStateView(title: "Preparing System", message: "Your hunter profile is being created.", icon: "hourglass")
                    }
                }
                .padding()
            }
            .navigationTitle("ShadowFit")
            .shadowFitBackground()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Welcome, Hunter")
                .font(.largeTitle.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Text("Daily quests, meals, and rewards are ready.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private func progressionCard(_ profile: UserProfile) -> some View {
        HStack(spacing: 16) {
            LevelBadgeView(level: profile.level)
            VStack(alignment: .leading, spacing: 12) {
                Text("Current Rank")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary)
                Text("Level \(profile.level) Hunter")
                    .font(.title3.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                XPProgressBar(currentXP: profile.currentXP, neededXP: ProgressionService.xpNeeded(for: profile.level))
            }
        }
        .shadowFitCard()
    }

    private func statsGrid(_ profile: UserProfile) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatCardView(title: "Tokens", value: "\(profile.bonusTokens)", icon: "hexagon.fill", tint: AppTheme.warning)
            StatCardView(title: "Streak", value: "\(profile.streakDays)d", icon: "flame.fill", tint: .orange)
            StatCardView(title: "Today", value: "\(todayCompletions.count)", icon: "checkmark.seal.fill", tint: AppTheme.cyan)
            StatCardView(title: "Total XP", value: "\(profile.totalXP)", icon: "bolt.fill", tint: AppTheme.blue)
        }
    }

    private var actionRow: some View {
        HStack(spacing: 12) {
            PrimaryActionButton(title: "Start Quest", systemImage: "play.fill") { selectedTab = 1 }
            PrimaryActionButton(title: "Log Meal", systemImage: "plus") { selectedTab = 2 }
        }
    }

    private var nutritionSnapshot: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today's Fuel")
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            MacroProgressView(title: "Calories", value: Double(totals.calories), goal: Double(goal.dailyCalories), unit: "kcal", tint: AppTheme.purple)
            MacroProgressView(title: "Protein", value: totals.protein, goal: goal.dailyProtein, unit: "g", tint: AppTheme.cyan)
        }
        .shadowFitCard()
    }

    private var recentCompletions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Completions")
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            if completions.isEmpty {
                Text("No completed quests yet.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                ForEach(completions.prefix(3)) { completion in
                    HStack {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(AppTheme.cyan)
                        VStack(alignment: .leading) {
                            Text(completion.workoutTitle)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(completion.completedAt, style: .date)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Spacer()
                        Text("+\(completion.xpEarned) XP")
                            .font(.caption.weight(.black))
                            .foregroundStyle(AppTheme.warning)
                    }
                }
            }
        }
        .shadowFitCard()
    }
}
