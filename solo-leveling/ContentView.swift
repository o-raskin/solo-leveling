import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        RootTabView()
    }
}

/// Tab shell: five primary areas, a floating "resume workout" accessory, global system toasts
/// and the full-screen workout session.
struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage("dailyReminderEnabled") private var dailyReminderEnabled = false
    @AppStorage("dailyReminderHour") private var dailyReminderHour = 23
    @AppStorage("dailyReminderMinute") private var dailyReminderMinute = 0
    @Bindable private var router = AppRouter.shared
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingProtocol.orderIndex) private var protocols: [TrainingProtocol]

    var body: some View {
        TabView(selection: $router.selectedTab) {
            Tab("Today", systemImage: "sun.max", value: AppTab.dashboard) {
                DashboardView()
            }
            Tab("Training", systemImage: "figure.strengthtraining.traditional", value: AppTab.training) {
                TrainingView()
            }
            Tab("Quests", systemImage: "checklist", value: AppTab.quests) {
                DailyQuestsView()
            }
            Tab("History", systemImage: "calendar", value: AppTab.history) {
                TrainingHistoryView()
            }
            Tab("Profile", systemImage: "person.crop.circle.fill", value: AppTab.profile) {
                ProfileView()
            }
        }
        .tint(AppTheme.cyan)
        .tabBarMinimizeBehavior(.never)
        .tabViewBottomAccessory(isEnabled: resumableWorkout != nil) {
            if let resumableWorkout {
                ResumeWorkoutAccessory(draft: resumableWorkout) {
                    router.openWorkout(protocolID: resumableWorkout.training.id)
                }
            }
        }
        .onChange(of: router.selectedTab) { _, _ in
            HapticFeedback.selection()
        }
        .systemToastHost(isActive: router.activeWorkout == nil)
        .fullScreenCover(item: $router.activeWorkout, onDismiss: { router.draftDidChange() }) { launch in
            WorkoutSessionContainer(protocolID: launch.id)
        }
        .preferredColorScheme(.dark)
        .task {
            SeedDataService.seedIfNeeded(modelContext: modelContext)
            guard !UITestSession.isEnabled else { return }
            _ = await DailyReminderNotificationService.sync(
                enabled: dailyReminderEnabled,
                hour: dailyReminderHour,
                minute: dailyReminderMinute
            )
        }
    }

    /// Today and Training already surface the saved workout in their main content.
    private var resumableWorkout: WorkoutDraftSummary? {
        _ = router.draftRevision
        guard router.selectedTab != .dashboard,
              router.selectedTab != .training,
              router.activeWorkout == nil,
              let index = profiles.first?.currentTrainingIndex,
              let training = protocols.first(where: { $0.trainingNumber == index })
        else { return nil }
        return WorkoutDraftSummary.load(for: training)
    }
}

/// Snapshot of a saved, unfinished workout draft.
struct WorkoutDraftSummary {
    let training: TrainingProtocol
    let loggedSets: Int
    let startedExercises: Int
    let startedAt: Date?

    static func load(for training: TrainingProtocol) -> WorkoutDraftSummary? {
        guard let states = TrainingDraftStore.load(for: training.id) else { return nil }
        let hasProgress = states.values.contains {
            $0.completedSets > 0 || $0.extraSets > 0 || !$0.setSnapshots.isEmpty || $0.hasMetricEdits
        }
        guard hasProgress else { return nil }
        return WorkoutDraftSummary(
            training: training,
            loggedSets: states.values.reduce(0) { $0 + $1.completedSets + $1.extraSets },
            startedExercises: states.values.filter { $0.completedSets + $0.extraSets > 0 }.count,
            startedAt: TrainingDraftStore.sessionStartDate(for: training.id)
        )
    }
}

private struct ResumeWorkoutAccessory: View {
    let draft: WorkoutDraftSummary
    let onResume: () -> Void
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        Button(action: onResume) {
            HStack(spacing: 10) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.cyan)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 0) {
                    Text("Resume \(draft.training.title)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                    if placement != .inline {
                        Text(subtitle)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                Image(systemName: "play.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.cyan)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Resume \(draft.training.title), \(draft.loggedSets) \(draft.loggedSets == 1 ? "set" : "sets") logged")
        .accessibilityIdentifier("resumeWorkoutAccessory")
    }

    private var subtitle: String {
        var parts = ["\(draft.loggedSets) \(draft.loggedSets == 1 ? "set" : "sets") logged"]
        if let startedAt = draft.startedAt {
            parts.append("started \(startedAt.formatted(date: .omitted, time: .shortened))")
        }
        return parts.joined(separator: " · ")
    }
}

/// Hosts the active workout in its own navigation stack inside a full-screen cover.
struct WorkoutSessionContainer: View {
    let protocolID: UUID
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \TrainingProtocol.orderIndex) private var protocols: [TrainingProtocol]

    var body: some View {
        NavigationStack {
            if let training = protocols.first(where: { $0.id == protocolID }) {
                TrainingDetailView(training: training, presentation: .modal)
            } else {
                HunterEmptyState(systemImage: "exclamationmark.triangle.fill", title: "Workout unavailable", message: "Open Training to choose a workout.", tint: AppTheme.warning)
                    .padding()
                    .hunterDetailScreen()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { dismiss() }
                        }
                    }
            }
        }
        .systemToastHost()
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [UserProfile.self, TrainingProtocol.self, TrainingExercise.self, ExerciseProgress.self, TrainingCompletion.self, ExerciseSetLog.self, CardioProtocol.self, CardioSession.self, CardioProgress.self, DailyQuest.self, DailyQuestCompletion.self, PenaltyReport.self, ActivityLog.self, Reward.self, RewardRedemption.self, FoodEntry.self, NutritionGoal.self], inMemory: true)
}
