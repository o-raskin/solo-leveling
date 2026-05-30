 import SwiftUI
import SwiftData

struct NutritionView: View {
    @Query(sort: \FoodEntry.createdAt, order: .reverse) private var foodEntries: [FoodEntry]
    @Query private var goals: [NutritionGoal]
    @State private var showingForm = false

    private var goal: NutritionGoal { goals.first ?? NutritionGoal() }
    private var totals: NutritionTotals { NutritionService.totals(for: foodEntries) }
    private var todayEntries: [FoodEntry] { foodEntries.filter { Calendar.current.isDateInToday($0.createdAt) } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    totalsCard
                    aiPlaceholder
                    foodList
                }
                .padding()
            }
            .navigationTitle("Nutrition")
            .toolbar {
                Button {
                    HapticFeedback.strongImpact()
                    showingForm = true
                } label: {
                    Label("Add Meal", systemImage: "plus")
                }
            }
            .sheet(isPresented: $showingForm) {
                FoodEntryFormView()
            }
            .shadowFitBackground()
        }
    }

    private var totalsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Daily Nutrition")
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            MacroProgressView(title: "Calories", value: Double(totals.calories), goal: Double(goal.dailyCalories), unit: "kcal", tint: AppTheme.purple)
            MacroProgressView(title: "Protein", value: totals.protein, goal: goal.dailyProtein, unit: "g", tint: AppTheme.cyan)
            MacroProgressView(title: "Fat", value: totals.fat, goal: goal.dailyFat, unit: "g", tint: AppTheme.warning)
            MacroProgressView(title: "Carbs", value: totals.carbs, goal: goal.dailyCarbs, unit: "g", tint: AppTheme.blue)
        }
        .shadowFitCard()
    }

    private var aiPlaceholder: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "camera.viewfinder")
                    .font(.title2)
                    .foregroundStyle(AppTheme.cyan)
                VStack(alignment: .leading, spacing: 3) {
                    Text("AI Food Scan")
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Coming later: estimate calories and macros from a photo")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
            }
            Button("Scan Meal") { }
                .buttonStyle(.bordered)
                .disabled(true)
        }
        .shadowFitCard()
    }

    private var foodList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today's Meals")
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            if todayEntries.isEmpty {
                EmptyStateView(title: "No Meals Logged", message: "Add a manual entry to track today's fuel.", icon: "fork.knife.circle")
            } else {
                ForEach(todayEntries) { entry in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("P \(Int(entry.protein))g • F \(Int(entry.fat))g • C \(Int(entry.carbs))g")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Spacer()
                        Text("\(entry.calories) kcal")
                            .font(.caption.weight(.black))
                            .foregroundStyle(AppTheme.warning)
                    }
                    .shadowFitCard()
                }
            }
        }
    }
}
