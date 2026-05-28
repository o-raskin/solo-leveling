import SwiftUI
import SwiftData

struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(selectedTab: $selectedTab)
                .tabItem { Label("Dashboard", systemImage: "sparkles") }
                .tag(0)

            WorkoutsView()
                .tabItem { Label("Training", systemImage: "figure.strengthtraining.traditional") }
                .tag(1)

            DailyQuestsView()
                .tabItem { Label("Quests", systemImage: "checklist") }
                .tag(2)

            NutritionView()
                .tabItem { Label("Nutrition", systemImage: "fork.knife") }
                .tag(3)

            RewardsView()
                .tabItem { Label("Rewards", systemImage: "gift.fill") }
                .tag(4)

            HistoryView()
                .tabItem { Label("Log", systemImage: "calendar") }
                .tag(5)
        }
        .tint(AppTheme.cyan)
        .task {
            SeedDataService.seedIfNeeded(modelContext: modelContext)
        }
    }
}
