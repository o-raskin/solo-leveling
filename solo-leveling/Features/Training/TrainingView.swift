import SwiftData
import SwiftUI

struct TrainingView: View {
    @Query(sort: \TrainingProtocol.orderIndex) private var protocols: [TrainingProtocol]
    @Query private var exercises: [TrainingExercise]
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var completions: [TrainingCompletion]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @Query(sort: \ExerciseProgress.exerciseXP, order: .reverse) private var exerciseProgress: [ExerciseProgress]
    @State private var showCardioLog = false
    @State private var showExercisePreview = false
    private let router = AppRouter.shared

    private var profile: UserProfile? {
        profiles.first
    }

    private var weeklyCardioCount: Int {
        min(ProgressionService.weeklyCardioSessions(from: cardioSessions).filter(\.countedTowardMandatoryWeeklyTarget).count, 2)
    }

    private var currentProtocol: TrainingProtocol? {
        protocols.first { $0.trainingNumber == profile?.currentTrainingIndex }
    }

    private var weeks: [Int] {
        Array(Set(protocols.map(\.weekNumber))).sorted()
    }

    private var clearedThisCycle: Int {
        protocols.filter(isCompletedInCurrentCycle).count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.m) {
                    if let currentProtocol {
                        nextGateSection(currentProtocol)
                    }
                    scheduleLink
                    cardioSection
                }
                .hunterScreenPadding()
            }
            .scrollIndicators(.hidden)
            .hunterRootScreen(title: "Training Protocols")
            .sheet(isPresented: $showCardioLog) { CardioLogView() }
            .onChange(of: currentProtocol?.id) { _, _ in showExercisePreview = false }
        }
    }

    // MARK: Next gate

    private func nextGateSection(_ training: TrainingProtocol) -> some View {
        let protocolExercises = exercises(for: training)
        let draft = draftSummary(for: training)
        let planSummary = [
            "\(protocolExercises.count) exercises",
            training.estimatedDurationMinutes.map { "About \($0) min" },
        ].compactMap { $0 }.joined(separator: " · ")
        let summary: String = switch draft?.loggedSets {
        case nil: planSummary
        case 0: "Set adjustments saved"
        case 1: "1 set logged"
        case let count?: "\(count) sets logged"
        }

        return VStack(alignment: .leading, spacing: 12) {
            SystemLabel(text: "Gate \(training.trainingNumber) · Week \(training.weekNumber)", tint: AppTheme.cyan, icon: "diamond")
            Text(training.title)
                .font(.hudLargeTitle)
                .foregroundStyle(AppTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(summary)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            PrimaryActionButton(
                title: draft == nil ? "Start workout" : "Resume workout",
                systemImage: "play.fill"
            ) {
                router.openWorkout(protocolID: training.id)
            }
            .accessibilityIdentifier("enterCurrentGateButton")

            DisclosureGroup(isExpanded: $showExercisePreview) {
                VStack(spacing: 0) {
                    ForEach(Array(protocolExercises.enumerated()), id: \.element.id) { index, exercise in
                        ExercisePlanLine(index: index + 1, exercise: exercise, progress: progress(for: exercise))
                        if index < protocolExercises.count - 1 {
                            Divider().overlay(AppTheme.hairline)
                        }
                    }
                }
                .padding(.top, 8)
            } label: {
                Text("Preview exercises")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(minHeight: 44, alignment: .leading)
            }
            .tint(AppTheme.cyan)
            .accessibilityIdentifier("trainingExercisePreview")
        }
        .hunterPanel(tint: AppTheme.cyan, emphasis: .active, padding: 16)
    }

    // MARK: Program map

    private var scheduleLink: some View {
        NavigationLink {
            ScrollView {
                programSection
                    .hunterScreenPadding()
            }
            .hunterDetailScreen(title: "Workout schedule")
        } label: {
            NavigationRowLabel(
                title: "Workout schedule",
                subtitle: "\(clearedThisCycle) of \(protocols.count) workouts this cycle",
                systemImage: "calendar",
                tint: AppTheme.purple
            )
            .hunterPanel(tint: AppTheme.purple, padding: 12)
        }
        .buttonStyle(HunterPressStyle())
        .accessibilityIdentifier("trainingSchedule")
    }

    private var programSection: some View {
        LazyVStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
            ForEach(weeks, id: \.self) { week in
                let weekProtocols = protocols.filter { $0.weekNumber == week }
                VStack(alignment: .leading, spacing: 0) {
                    SectionHeader(title: "Week \(week)", tint: AppTheme.purple) {
                        Text("\(weekProtocols.filter(isCompletedInCurrentCycle).count) of \(weekProtocols.count)")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .padding(.bottom, AppTheme.Spacing.s)

                    ForEach(Array(weekProtocols.enumerated()), id: \.element.id) { index, training in
                        programRow(training, isLastInWeek: index == weekProtocols.count - 1)
                    }
                }
                .hunterPanel(tint: AppTheme.purple, padding: AppTheme.Spacing.m)
            }
        }
    }

    @ViewBuilder
    private func programRow(_ training: TrainingProtocol, isLastInWeek: Bool) -> some View {
        let trainingStatus = status(for: training)
        let row = ProgramNodeRow(
            training: training,
            exerciseCount: exercises(for: training).count,
            status: trainingStatus,
            showsConnector: !isLastInWeek
        )

        if canOpen(training) {
            Button {
                router.openWorkout(protocolID: training.id)
            } label: {
                row
            }
            .buttonStyle(HunterPressStyle(scale: 0.98))
            .accessibilityIdentifier("trainingProtocol-\(training.trainingNumber)")
        } else {
            NavigationLink {
                TrainingDetailView(training: training)
            } label: {
                row
            }
            .buttonStyle(HunterPressStyle(scale: 0.98))
            .accessibilityIdentifier("trainingProtocol-\(training.trainingNumber)")
        }
    }

    // MARK: Cardio

    private var cardioSection: some View {
        let metGoal = weeklyCardioCount >= 2
        return Button {
            showCardioLog = true
        } label: {
            NavigationRowLabel(
                title: "Log cardio",
                subtitle: metGoal ? "Weekly goal met" : "\(weeklyCardioCount) of 2 qualifying sessions this week",
                systemImage: metGoal ? "checkmark" : "heart.fill",
                tint: metGoal ? AppTheme.success : AppTheme.cardio
            )
            .hunterPanel(tint: AppTheme.cardio, padding: 12)
        }
        .buttonStyle(HunterPressStyle())
        .accessibilityIdentifier("logCardioButton")
    }

    // MARK: Helpers

    private func exercises(for training: TrainingProtocol) -> [TrainingExercise] {
        exercises
            .filter { $0.trainingProtocol?.id == training.id }
            .sorted { $0.orderIndex < $1.orderIndex }
    }

    private func progress(for exercise: TrainingExercise) -> ExerciseProgress? {
        let key = ProgressionService.exerciseProgressKey(for: exercise.name)
        return exerciseProgress.first { ProgressionService.exerciseProgressKey(for: $0.exerciseName) == key }
    }

    private func draftSummary(for training: TrainingProtocol) -> WorkoutDraftSummary? {
        _ = router.draftRevision
        return WorkoutDraftSummary.load(for: training)
    }

    private func status(for training: TrainingProtocol) -> String {
        if training.trainingNumber == profile?.currentTrainingIndex {
            return "recommended"
        }
        if isCompletedInCurrentCycle(training) {
            return "completed"
        }
        return "locked"
    }

    private func canOpen(_ training: TrainingProtocol) -> Bool {
        training.trainingNumber == profile?.currentTrainingIndex
    }

    private func isCompletedInCurrentCycle(_ training: TrainingProtocol) -> Bool {
        completions.contains {
            !$0.isReverted &&
                $0.trainingProtocol?.id == training.id &&
                isInCurrentTrainingCycle($0)
        }
    }

    private func isInCurrentTrainingCycle(_ completion: TrainingCompletion) -> Bool {
        guard let cycleStart = currentCycleStartedAt else { return true }
        return completion.completedAt > cycleStart
    }

    private var currentCycleStartedAt: Date? {
        completions
            .filter { !$0.isReverted && $0.trainingProtocol?.trainingNumber == 11 }
            .map(\.completedAt)
            .max()
    }
}

// MARK: - Rows

private struct ExercisePlanLine: View {
    let index: Int
    let exercise: TrainingExercise
    let progress: ExerciseProgress?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 10))
        return HStack(alignment: .top, spacing: 8) {
            Text("\(index)")
                .font(.caption2.weight(.heavy).monospacedDigit())
                .foregroundStyle(AppTheme.textMuted)
                .padding(.top, 2)
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("\(exercise.plannedSets) × \(exercise.plannedDurationSeconds.map { "\($0)s" } ?? exercise.plannedRepsText) · RPE \(exercise.plannedRPE)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(WeightDisplay.text(ProgressionService.effectivePlannedWeightText(for: exercise, progress: progress)))
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.strength)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}

private struct ProgramNodeRow: View {
    let training: TrainingProtocol
    let exerciseCount: Int
    let status: String
    let showsConnector: Bool

    private var tint: Color {
        switch status {
        case "recommended": AppTheme.strength
        case "completed": AppTheme.success
        default: AppTheme.locked
        }
    }

    private var icon: String {
        switch status {
        case "recommended": "scope"
        case "completed": "checkmark"
        default: "lock.fill"
        }
    }

    private var statusTitle: String {
        switch status {
        case "recommended": "Next"
        case "completed": "Completed"
        default: "Locked"
        }
    }

    private var workoutSummary: String {
        ["\(exerciseCount) exercises", training.estimatedDurationMinutes.map { "\($0) min" }]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(status == "locked" ? AnyShapeStyle(Color.white.opacity(0.06)) : AnyShapeStyle(tint.opacity(status == "recommended" ? 1 : 0.2)))
                    Circle()
                        .strokeBorder(tint.opacity(status == "locked" ? 0.35 : 0.9), lineWidth: 1.2)
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(status == "recommended" ? AppTheme.void : tint)
                }
                .frame(width: 30, height: 30)
                .shadow(color: status == "recommended" ? tint.opacity(0.7) : .clear, radius: 8)

                if showsConnector {
                    Rectangle()
                        .fill(LinearGradient(colors: [tint.opacity(0.5), AppTheme.hairline], startPoint: .top, endPoint: .bottom))
                        .frame(width: 2)
                        .frame(minHeight: 22)
                }
            }
            .accessibilityHidden(true)

            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(training.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("\(statusTitle) · \(workoutSummary)")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 6)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.textMuted)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 6)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
