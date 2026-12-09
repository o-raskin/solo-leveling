import SwiftData
import SwiftUI

private struct InteractivePopGestureDisabler: UIViewControllerRepresentable {
    var isDisabled = true

    func makeUIViewController(context _: Context) -> UIViewController {
        UIViewController()
    }

    func updateUIViewController(_ viewController: UIViewController, context _: Context) {
        let isDisabled = isDisabled
        DispatchQueue.main.async {
            viewController.navigationController?.interactivePopGestureRecognizer?.isEnabled = !isDisabled
        }
    }

    static func dismantleUIViewController(_ viewController: UIViewController, coordinator _: ()) {
        viewController.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }
}

private extension View {
    /// Blocks swipe-back only while a workout can be logged; review screens keep the gesture.
    func disablesInteractivePopGesture(_ isDisabled: Bool = true) -> some View {
        background(InteractivePopGestureDisabler(isDisabled: isDisabled).frame(width: 0, height: 0))
    }
}

struct TrainingDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingExercise.orderIndex) private var allExercises: [TrainingExercise]
    @Query(sort: \TrainingProtocol.orderIndex) private var allProtocols: [TrainingProtocol]
    @Query private var progressRecords: [ExerciseProgress]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var completions: [TrainingCompletion]
    @Query private var setLogs: [ExerciseSetLog]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @Query private var dailyQuests: [DailyQuest]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var questCompletions: [DailyQuestCompletion]
    let training: TrainingProtocol
    var presentation: WorkoutPresentation = .push
    @AppStorage(RestTimerContext.durationStorageKey) private var restTimerSeconds = Int(RestTimerContext.defaultDuration)
    @State private var sessionStart: Date?
    @State private var selectedExerciseID: UUID?
    @State private var states: [UUID: ExerciseExecutionState] = [:]
    @State private var restTimerContext: RestTimerContext?
    @State private var restServiceTask: Task<Void, Never>?
    @State private var metricEditContext: ExerciseMetricEditContext?
    @State private var systemMessage = ""
    @State private var showSystemMessage = false
    @State private var result: ProtocolCompletionResult?
    @State private var guideContext: ExerciseGuideContext?
    @State private var showExerciseList = false
    @State private var showCompleteProtocolConfirmation = false
    @State private var showExitWorkoutConfirmation = false

    private var exercises: [TrainingExercise] {
        allExercises.filter { $0.trainingProtocol?.id == training.id }.sorted { $0.orderIndex < $1.orderIndex }
    }

    private var isRecommendedProtocol: Bool {
        training.trainingNumber == profiles.first?.currentTrainingIndex
    }

    private var completedExerciseCount: Int {
        exercises.filter { (states[$0.id]?.completedSets ?? 0) + (states[$0.id]?.extraSets ?? 0) > 0 }.count
    }

    private var fullyCompletedExerciseCount: Int {
        exercises.filter { (states[$0.id]?.completedSets ?? 0) >= $0.plannedSets }.count
    }

    private var canCompleteProtocol: Bool {
        ProgressionService.canCompleteTrainingProtocol(
            totalExercises: exercises.count,
            exercisesWithCompletedSets: completedExerciseCount
        )
    }

    private var hasWorkoutDraft: Bool {
        states.values.contains {
            $0.completedSets > 0 ||
                $0.extraSets > 0 ||
                !$0.setSnapshots.isEmpty ||
                $0.hasMetricEdits
        }
    }

    private var isCompletedProtocol: Bool {
        completions.contains {
            !$0.isReverted &&
                $0.trainingProtocol?.id == training.id &&
                isInCurrentTrainingCycle($0)
        }
    }

    private var completedProtocolLog: TrainingCompletion? {
        completions.first {
            !$0.isReverted &&
                $0.trainingProtocol?.id == training.id &&
                isInCurrentTrainingCycle($0)
        }
    }

    private var selectedExercise: TrainingExercise? {
        if let exercise = guideContext?.exercise {
            return exercise
        }
        guard let selectedExerciseID else { return nil }
        return exercises.first { $0.id == selectedExerciseID }
    }

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if isRecommendedProtocol {
                        activeWorkoutContent(scrollProxy: scrollProxy)
                    } else if isCompletedProtocol {
                        completedReviewContent
                    } else {
                        lockedPreviewContent
                    }
                }
                .hunterScreenPadding()
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if isRecommendedProtocol {
                    bottomDock(scrollProxy: scrollProxy)
                }
            }
        }
        .task(id: restTimerContext?.endsAt) {
            guard let context = restTimerContext else { return }
            let remaining = context.endsAt.timeIntervalSinceNow
            if remaining > 0 {
                try? await Task.sleep(for: .seconds(remaining))
            }
            guard !Task.isCancelled, restTimerContext?.id == context.id else { return }
            finishRest()
        }
        .hunterDetailScreen(title: training.title, subtitle: navigationSubtitle)
        .navigationBarBackButtonHidden(isRecommendedProtocol)
        .toolbar {
            if isRecommendedProtocol || presentation == .modal {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: requestWorkoutExit) {
                        Image(systemName: presentation == .modal ? "chevron.down" : "chevron.left")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityLabel("Exit workout")
                }
            }
            if isRecommendedProtocol {
                ToolbarItem(placement: .topBarTrailing) {
                    if guideContext != nil {
                        Button("Close guide", action: closeGuide)
                    } else {
                        Button("Finish", action: requestProtocolCompletion)
                            .accessibilityIdentifier("finishWorkoutButton")
                    }
                }
            }
        }
        .disablesInteractivePopGesture(isRecommendedProtocol)
        .onAppear {
            initializeDrafts()
            sessionStart = TrainingDraftStore.sessionStartDate(for: training.id)
        }
        .onDisappear {
            stopRestServicesIfNeeded()
        }
        .alert(canCompleteProtocol ? "Finish workout?" : "Workout isn’t ready to save", isPresented: $showCompleteProtocolConfirmation) {
            if canCompleteProtocol {
                Button("Cancel", role: .cancel) {}
                Button("Save workout", action: completeProtocol)
            } else {
                Button("Keep training", role: .cancel) {}
            }
        } message: {
            Text(completeProtocolConfirmationMessage)
        }
        .alert("Exit workout?", isPresented: $showExitWorkoutConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Keep Draft") {
                dismiss()
            }
            Button("Discard", role: .destructive) {
                TrainingDraftStore.remove(for: training.id)
                dismiss()
            }
        } message: {
            Text("Keep this workout to resume later, or discard its logged sets and metric changes.")
        }
        .alert("Couldn’t save workout", isPresented: $showSystemMessage) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(systemMessage)
        }
        .sheet(item: $metricEditContext) { context in
            ExerciseMetricEditSheet(context: context) { result in
                changeMetrics(for: context.exercise, result: result)
            }
        }
        .sheet(item: $result) { report in
            ProtocolCompletionReportView(result: report) {
                result = nil
                dismiss()
            }
            .interactiveDismissDisabled()
        }
    }

    // MARK: - Active workout

    @ViewBuilder
    private func activeWorkoutContent(scrollProxy: ScrollViewProxy) -> some View {
        WorkoutHUD(
            sessionStart: sessionStart,
            completedSets: totalLoggedPlannedSets,
            plannedSets: totalPlannedSets
        )
        .id("workout-progress")

        if let exercise = selectedExercise,
           let index = exercises.firstIndex(where: { $0.id == exercise.id })
        {
            exerciseCard(exercise, index: index + 1, scrollProxy: scrollProxy)
        }

        if guideContext == nil, exercises.contains(where: { $0.id != selectedExerciseID }) {
            DisclosureGroup(isExpanded: $showExerciseList) {
                VStack(spacing: 8) {
                    ForEach(Array(exercises.enumerated()), id: \.element.id) { index, exercise in
                        if exercise.id != selectedExerciseID {
                            exerciseCard(exercise, index: index + 1, scrollProxy: scrollProxy)
                        }
                    }
                }
                .padding(.top, 10)
            } label: {
                Text(selectedExerciseID == nil ? "Exercises" : "Other exercises")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(minHeight: 44, alignment: .leading)
            }
            .tint(AppTheme.cyan)
            .accessibilityIdentifier("workoutExerciseList")
        }
    }

    private func exerciseCard(_ exercise: TrainingExercise, index: Int, scrollProxy: ScrollViewProxy) -> some View {
        let isSelected = selectedExerciseID == exercise.id
        let isExpandedGuide = guideContext?.exercise.id == exercise.id
        let state = states[exercise.id] ?? initialState(for: exercise)
        let nextSetNumber = state.completedSets + state.extraSets + 1
        return WorkoutExerciseCard(
            index: index,
            totalExercises: exercises.count,
            exercise: exercise,
            progress: progress(for: exercise),
            state: state,
            isSelected: isSelected,
            setRows: isSelected ? setRows(for: exercise, state: state) : [],
            previousSummary: isSelected ? previousSessionSummary(for: exercise, setNumber: nextSetNumber) : nil,
            currentWeight: isSelected ? snapshotWeight(for: exercise, state: state, setNumber: nextSetNumber) : nil,
            guide: isExpandedGuide ? guideContext?.guide : nil,
            isGuideExpanded: isExpandedGuide,
            onSelect: { selectExercise(exercise.id, scrollProxy: scrollProxy) },
            onEditMetrics: { field in openMetricEditor(for: exercise, initialField: field) },
            onAdjust: { adjustment in adjustMetric(for: exercise, adjustment: adjustment) },
            onApplySuggestion: { weight in
                changeMetrics(for: exercise, result: ExerciseMetricEditResult(weight: weight, durationSeconds: nil, reps: nil))
                HapticFeedback.success()
            },
            onUndoLastSet: { undoLastSet(for: exercise) },
            onClose: {
                closeExercise(exercise)
                scrollToActiveExercise(scrollProxy)
            },
            onReopen: {
                reopenExercise(exercise)
                showExerciseList = false
                scrollToActiveExercise(scrollProxy)
            },
            onToggleGuide: {
                if isExpandedGuide {
                    closeGuide()
                } else {
                    openGuide(for: exercise, scrollProxy: scrollProxy)
                }
            }
        )
    }

    private func bottomDock(scrollProxy: ScrollViewProxy) -> some View {
        Group {
            if guideContext == nil {
                if let exercise = selectedExercise, let state = states[exercise.id], !state.isClosed {
                    setDock(for: exercise, state: state, scrollProxy: scrollProxy)
                } else if let next = nextUnfinishedExercise(after: nil) {
                    SetActionDock(
                        title: "Up next",
                        subtitle: next.name,
                        primaryTitle: "Start exercise",
                        primaryIcon: "play.fill",
                        primaryIdentifier: "startNextExerciseButton",
                        onPrimary: { selectExercise(next.id, scrollProxy: scrollProxy) }
                    )
                } else if canCompleteProtocol {
                    SetActionDock(
                        title: "Workout ready to save",
                        primaryTitle: "Finish workout",
                        primaryIcon: "checkmark",
                        primaryIdentifier: "dockFinishButton",
                        onPrimary: requestProtocolCompletion
                    )
                }
            }
        }
        .frame(maxWidth: 720)
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func setDock(for exercise: TrainingExercise, state: ExerciseExecutionState, scrollProxy: ScrollViewProxy) -> some View {
        let nextSetNumber = state.completedSets + state.extraSets + 1
        let rest = restTimerContext.map { context in
            WorkoutRestControls(context: context, onAdjust: adjustRest(by:), onSkip: skipRest)
        }
        if state.completedSets < exercise.plannedSets {
            SetActionDock(
                title: "Set \(nextSetNumber) of \(exercise.plannedSets)",
                subtitle: targetText(for: exercise, state: state, setNumber: nextSetNumber),
                primaryTitle: rest == nil ? "Log set" : "Log set now",
                primaryIcon: "checkmark",
                primaryIdentifier: "completeSetButton",
                onPrimary: { completeSet(for: exercise, isExtra: false) },
                rest: rest
            )
        } else if let next = nextUnfinishedExercise(after: exercise) {
            SetActionDock(
                title: "Up next",
                subtitle: next.name,
                primaryTitle: "Next exercise",
                primaryIcon: "arrow.right",
                primaryIdentifier: "nextExerciseButton",
                onPrimary: { selectExercise(next.id, scrollProxy: scrollProxy) },
                rest: rest,
                secondaryTitle: "Log extra set",
                secondaryIdentifier: "extraSetButton",
                onSecondary: { completeSet(for: exercise, isExtra: true) }
            )
        } else {
            SetActionDock(
                title: "Workout ready to save",
                primaryTitle: "Finish workout",
                primaryIcon: "checkmark",
                primaryIdentifier: "dockFinishButton",
                onPrimary: requestProtocolCompletion,
                rest: rest,
                secondaryTitle: "Log extra set",
                secondaryIdentifier: "extraSetButton",
                onSecondary: { completeSet(for: exercise, isExtra: true) }
            )
        }
    }

    // MARK: - Review modes

    @ViewBuilder
    private var completedReviewContent: some View {
        ResultHeroCard(
            title: "Workout completed",
            subtitle: completedProtocolLog.map { "Logged \($0.completedAt.formatted(date: .abbreviated, time: .omitted))" } ?? "Logged this cycle",
            icon: "checkmark.seal.fill",
            tint: AppTheme.success,
            eyebrow: "Week \(training.weekNumber)"
        )

        ForEach(exercises) { exercise in
            let logs = completedSetLogs(for: exercise)
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(exercise.name)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(planDescription(for: exercise))
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    PillView(text: "\(logs.count) sets", tint: AppTheme.success)
                }

                if !exercise.notes.isEmpty {
                    Text(exercise.notes)
                        .font(.caption)
                        .foregroundStyle(AppTheme.warning)
                }

                if logs.isEmpty {
                    Label("No logged sets found for this exercise.", systemImage: "info.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    VStack(spacing: 6) {
                        ForEach(logs) { log in
                            completedSetLogRow(log)
                        }
                    }
                }
            }
            .hunterPanel(tint: AppTheme.success)
        }
    }

    @ViewBuilder
    private var lockedPreviewContent: some View {
        ResultHeroCard(
            title: "Workout preview",
            subtitle: "Complete the earlier workouts in this cycle to unlock this one.",
            icon: "lock.fill",
            tint: AppTheme.locked,
            eyebrow: "Week \(training.weekNumber)"
        )

        VStack(spacing: 0) {
            ForEach(Array(exercises.enumerated()), id: \.element.id) { index, exercise in
                HStack(spacing: 12) {
                    Text(String(format: "%02d", index + 1))
                        .font(.caption.weight(.heavy).monospacedDigit())
                        .foregroundStyle(AppTheme.textMuted)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.name)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(planDescription(for: exercise))
                            .font(.caption)
                            .foregroundStyle(AppTheme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 10)
                if index < exercises.count - 1 {
                    Divider().overlay(AppTheme.hairline)
                }
            }
        }
        .hunterPanel(tint: AppTheme.locked)
    }

    // MARK: - Workout helpers

    private var navigationSubtitle: String {
        if isRecommendedProtocol {
            return "Week \(training.weekNumber) · In progress"
        }
        if isCompletedProtocol {
            return "Week \(training.weekNumber) · Completed"
        }
        return "Week \(training.weekNumber) · Locked"
    }

    private var totalPlannedSets: Int {
        exercises.reduce(0) { $0 + $1.plannedSets }
    }

    /// Planned sets logged across the protocol (extra sets excluded so the bar caps at 100%).
    private var totalLoggedPlannedSets: Int {
        exercises.reduce(0) { total, exercise in
            total + min(states[exercise.id]?.completedSets ?? 0, exercise.plannedSets)
        }
    }

    private var totalLoggedSets: Int {
        exercises.reduce(0) { total, exercise in
            total + (states[exercise.id]?.completedSets ?? 0) + (states[exercise.id]?.extraSets ?? 0)
        }
    }

    /// Weight × reps across sets logged in this session.
    private var sessionVolume: Double {
        exercises.reduce(0) { total, exercise in
            guard let state = states[exercise.id] else { return total }
            let logged = state.completedSets + state.extraSets
            return total + state.setSnapshots
                .filter { $0.setNumber <= logged }
                .reduce(0) { partial, snapshot in
                    guard let weight = snapshot.weight, let reps = snapshot.reps else { return partial }
                    return partial + weight * Double(reps)
                }
        }
    }

    private func setRows(for exercise: TrainingExercise, state: ExerciseExecutionState) -> [WorkoutSetRow] {
        let logged = state.completedSets + state.extraSets
        let snapshots = Dictionary(
            state.setSnapshots.filter { $0.setNumber <= logged }.map { ($0.setNumber, $0) },
            uniquingKeysWith: { _, latest in latest }
        )

        var rows: [WorkoutSetRow] = (1 ... max(exercise.plannedSets, 1)).map { setNumber in
            let status: WorkoutSetRow.Status = if setNumber <= state.completedSets {
                .done
            } else if setNumber == state.completedSets + 1, !state.isClosed {
                .current
            } else {
                .upcoming
            }
            return WorkoutSetRow(
                setNumber: setNumber,
                label: "\(setNumber)",
                isExtra: false,
                targetText: targetText(for: exercise, state: state, setNumber: setNumber),
                resultText: snapshots[setNumber].map { snapshotText($0, exercise: exercise) },
                status: status
            )
        }

        if state.extraSets > 0 {
            for extraIndex in 1 ... state.extraSets {
                let setNumber = exercise.plannedSets + extraIndex
                rows.append(
                    WorkoutSetRow(
                        setNumber: setNumber,
                        label: "+\(extraIndex)",
                        isExtra: true,
                        targetText: "Extra set",
                        resultText: snapshots[setNumber].map { snapshotText($0, exercise: exercise) },
                        status: .done
                    )
                )
            }
        }
        return rows
    }

    private func targetText(for exercise: TrainingExercise, state: ExerciseExecutionState, setNumber: Int) -> String {
        let support = ProgressionService.metricInputSupport(for: exercise, progress: progress(for: exercise))
        var parts: [String] = []
        if support.includesWeight, let weight = snapshotWeight(for: exercise, state: state, setNumber: setNumber) {
            parts.append("\(ProgressionService.formatWeight(weight)) kg")
        }
        if let duration = state.actualDurationSeconds ?? exercise.plannedDurationSeconds, support.includesDuration || exercise.plannedDurationSeconds != nil {
            parts.append("\(duration)s")
        } else if let reps = state.actualReps ?? exercise.plannedRepsMax ?? exercise.plannedRepsMin {
            parts.append("\(reps) reps")
        }
        return parts.isEmpty ? exercise.plannedRepsText : parts.joined(separator: " × ")
    }

    private func snapshotText(_ snapshot: ExerciseSetSnapshot, exercise: TrainingExercise) -> String {
        var parts: [String] = []
        if let weight = snapshot.weight {
            parts.append("\(ProgressionService.formatWeight(weight)) kg")
        }
        if let duration = snapshot.durationSeconds, exercise.plannedDurationSeconds != nil || snapshot.reps == nil {
            parts.append("\(duration)s")
        } else if let reps = snapshot.reps {
            parts.append("\(reps)")
        }
        return parts.isEmpty ? "Done" : parts.joined(separator: " × ")
    }

    /// First exercise with planned sets remaining, searching after `current` and wrapping around.
    private func nextUnfinishedExercise(after current: TrainingExercise?) -> TrainingExercise? {
        let isUnfinished: (TrainingExercise) -> Bool = { exercise in
            let state = states[exercise.id] ?? initialState(for: exercise)
            return !state.isClosed && state.completedSets < exercise.plannedSets && exercise.id != current?.id
        }
        guard let current, let currentIndex = exercises.firstIndex(where: { $0.id == current.id }) else {
            return exercises.first(where: isUnfinished)
        }
        let ordered = exercises[(currentIndex + 1)...] + exercises[..<currentIndex]
        return ordered.first(where: isUnfinished)
    }

    private func openMetricEditor(for exercise: TrainingExercise, initialField: WorkoutMetricField) {
        let state = states[exercise.id] ?? initialState(for: exercise)
        let setNumber = state.completedSets + state.extraSets + 1
        metricEditContext = ExerciseMetricEditContext(
            exercise: exercise,
            currentWeight: snapshotWeight(for: exercise, state: state, setNumber: setNumber),
            currentDurationSeconds: state.actualDurationSeconds ?? exercise.plannedDurationSeconds,
            currentReps: state.actualReps ?? exercise.plannedRepsMax ?? exercise.plannedRepsMin,
            initialField: initialField
        )
    }

    /// Applies a stepper change through the same path as the metric editor, without the modal notice.
    private func adjustMetric(for exercise: TrainingExercise, adjustment: MetricAdjustment) {
        let state = states[exercise.id] ?? initialState(for: exercise)
        let editResult: ExerciseMetricEditResult
        switch adjustment {
        case let .weight(delta):
            let setNumber = state.completedSets + state.extraSets + 1
            let current = snapshotWeight(for: exercise, state: state, setNumber: setNumber) ?? 0
            let updated = max(0, ((current + delta) * 4).rounded() / 4)
            guard updated != current else { return }
            editResult = ExerciseMetricEditResult(weight: updated, durationSeconds: nil, reps: nil)
        case let .duration(delta):
            let current = state.actualDurationSeconds ?? exercise.plannedDurationSeconds ?? 0
            let updated = max(5, current + delta)
            guard updated != current else { return }
            editResult = ExerciseMetricEditResult(weight: nil, durationSeconds: updated, reps: nil)
        case let .reps(delta):
            let current = state.actualReps ?? exercise.plannedRepsMax ?? exercise.plannedRepsMin ?? 0
            let updated = max(1, current + delta)
            guard updated != current else { return }
            editResult = ExerciseMetricEditResult(weight: nil, durationSeconds: nil, reps: updated)
        }
        HapticFeedback.selection()
        changeMetrics(for: exercise, result: editResult)
    }

    // MARK: - Rest timer

    private func startRest(for exercise: TrainingExercise, completedSetNumber: Int) {
        RestTimerNotificationService.cancelRestFinishedNotification()
        let context = RestTimerContext(
            exerciseName: exercise.name,
            completedSetNumber: completedSetNumber,
            restDuration: TimeInterval(max(restTimerSeconds, 15))
        )
        restTimerContext = context
        scheduleRestServices(for: context)
    }

    private func scheduleRestServices(for context: RestTimerContext) {
        restServiceTask?.cancel()
        restServiceTask = Task {
            guard !Task.isCancelled, restTimerContext?.endsAt == context.endsAt else { return }
            let remaining = context.endsAt.timeIntervalSinceNow
            if remaining > 0 {
                await RestTimerNotificationService.scheduleRestFinishedNotification(after: remaining, exerciseName: context.exerciseName)
            }
            guard !Task.isCancelled, restTimerContext?.endsAt == context.endsAt else {
                if restTimerContext == nil {
                    RestTimerNotificationService.cancelRestFinishedNotification()
                }
                return
            }
            await RestTimerLiveActivityService.startRestTimer(
                exerciseName: context.exerciseName,
                completedSetNumber: context.completedSetNumber,
                startedAt: context.startedAt,
                duration: context.restDuration
            )
        }
    }

    private func adjustRest(by seconds: TimeInterval) {
        guard var context = restTimerContext else { return }
        let elapsed = Date.now.timeIntervalSince(context.startedAt)
        context.restDuration = min(max(context.restDuration + seconds, elapsed + 5), 600)
        restTimerContext = context
        HapticFeedback.selection()
        RestTimerNotificationService.cancelRestFinishedNotification()
        scheduleRestServices(for: context)
    }

    private func skipRest() {
        stopRestServicesIfNeeded()
    }

    private func finishRest() {
        restServiceTask?.cancel()
        restServiceTask = nil
        Task {
            await RestTimerLiveActivityService.endActiveRestTimers()
        }
        restTimerContext = nil
        HapticFeedback.success()
    }

    private func stopRestServicesIfNeeded() {
        guard restTimerContext != nil else { return }
        restServiceTask?.cancel()
        restServiceTask = nil
        RestTimerNotificationService.cancelRestFinishedNotification()
        Task {
            await RestTimerLiveActivityService.endActiveRestTimers()
        }
        restTimerContext = nil
    }

    private func initializeDrafts() {
        let draft = TrainingDraftStore.resume(for: training.id)
        if let savedStates = draft?.states {
            let exerciseIDs = Set(exercises.map(\.id))
            states = savedStates.filter { exerciseIDs.contains($0.key) }
        }
        for exercise in exercises where states[exercise.id] == nil {
            states[exercise.id] = initialState(for: exercise)
        }
        if let savedSelection = draft?.selectedExerciseID,
           let state = states[savedSelection], !state.isClosed
        {
            selectedExerciseID = savedSelection
        } else {
            let partialExercise = exercises.first { exercise in
                guard let state = states[exercise.id] else { return false }
                return state.completedSets > 0 && state.completedSets < exercise.plannedSets && !state.isClosed
            }
            selectedExerciseID = (partialExercise ?? nextUnfinishedExercise(after: nil))?.id
        }
    }

    private func requestWorkoutExit() {
        if hasWorkoutDraft {
            showExitWorkoutConfirmation = true
        } else {
            dismiss()
        }
    }

    private func requestProtocolCompletion() {
        showCompleteProtocolConfirmation = true
    }

    private func persistWorkoutDraft() {
        if hasWorkoutDraft {
            TrainingDraftStore.save(states, for: training.id, selectedExerciseID: selectedExerciseID)
        } else {
            TrainingDraftStore.remove(for: training.id)
        }
        sessionStart = TrainingDraftStore.sessionStartDate(for: training.id)
    }

    private var completeProtocolConfirmationMessage: String {
        guard canCompleteProtocol else {
            let remaining = exercises.count - completedExerciseCount
            if remaining == 1 {
                return "Log at least one set for the remaining exercise to save your workout."
            }
            if remaining > 1 {
                return "Log at least one set for each of the \(remaining) remaining exercises to save your workout."
            }
            return "This workout has no exercises to log."
        }
        let setSummary = totalLoggedSets == 1 ? "1 set will appear in History." : "\(totalLoggedSets) sets will appear in History."
        if fullyCompletedExerciseCount < exercises.count {
            return "\(setSummary) Finish all planned sets to earn the full-workout XP bonus."
        }
        return setSummary
    }

    private func selectExercise(_ id: UUID, scrollProxy: ScrollViewProxy) {
        guard selectedExerciseID != id else { return }
        selectedExerciseID = id
        showExerciseList = false
        persistWorkoutDraft()
        scrollToActiveExercise(scrollProxy)
    }

    private func openGuide(for exercise: TrainingExercise, scrollProxy: ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            guideContext = ExerciseGuideContext(exercise: exercise, guide: ExerciseGuideProvider.guide(for: exercise))
        }
        scrollToActiveExercise(scrollProxy)
    }

    private func scrollToActiveExercise(_ scrollProxy: ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            scrollProxy.scrollTo("workout-progress", anchor: .top)
        }
    }

    private func closeGuide() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            guideContext = nil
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

    private func initialState(for exercise: TrainingExercise) -> ExerciseExecutionState {
        let latestLog = latestCompletedSetLog(for: exercise)
        let progress = progress(for: exercise)
        let plannedWeights = ProgressionService.weightValues(from: exercise.plannedWeightText)
        let effectiveWeight = ProgressionService.effectivePlannedWeight(for: exercise, progress: progress)
        let planMaximum = ([exercise.plannedWeightValue].compactMap { $0 } + plannedWeights).max()
        let currentWeightOverridesPlan = progress?.lastUsedWeightValue.map { current in
            guard let planMaximum else { return true }
            return current > planMaximum
        } ?? false
        return ExerciseExecutionState(
            actualWeight: effectiveWeight ?? latestLog?.actualWeightValue,
            actualReps: latestLog?.actualReps ?? progress?.bestReps ?? exercise.plannedRepsMax ?? exercise.plannedRepsMin,
            actualDurationSeconds: latestLog?.actualDurationSeconds ?? progress?.bestDurationSeconds ?? exercise.plannedDurationSeconds,
            usesPlannedSetWeights: !currentWeightOverridesPlan && exercise.plannedWeightValue == nil && plannedWeights.count > 1
        )
    }

    /// Use one actual set from the previous session so its weight and reps stay paired.
    private func previousSessionSummary(for exercise: TrainingExercise, setNumber: Int) -> String? {
        guard let latest = latestCompletedSetLog(for: exercise) else { return nil }
        let previous = previousSetLogs(for: exercise, latest: latest).first { $0.setNumber == setNumber } ?? latest
        var parts: [String] = []
        if let weight = previous.actualWeightValue, weight > 0 {
            parts.append("\(ProgressionService.formatWeight(weight)) kg")
        }
        if exercise.plannedDurationSeconds != nil, let duration = previous.actualDurationSeconds {
            parts.append("\(duration)s")
        } else if let reps = previous.actualReps {
            parts.append("\(reps) reps")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " × ")
    }

    private func previousSetLogs(for exercise: TrainingExercise, latest: ExerciseSetLog) -> [ExerciseSetLog] {
        guard let completion = latest.trainingCompletion else { return [latest] }
        let key = exerciseProgressKey(exercise.name)
        return setLogs.filter {
            $0.trainingCompletion?.id == completion.id && $0.wasCompleted && exerciseProgressKey($0.exerciseName) == key
        }
    }

    private func workoutImprovements(for completedExercises: [TrainingExercise]) -> [String] {
        completedExercises.compactMap { exercise in
            guard let state = states[exercise.id], let latest = latestCompletedSetLog(for: exercise) else { return nil }
            let previousSets = previousSetLogs(for: exercise, latest: latest)
            let isTimed = exercise.plannedDurationSeconds != nil || exercise.progressionType == "duration"
            let improvements = state.setSnapshots.compactMap { set -> (amount: Int, weight: Double)? in
                let weight = set.weight ?? 0
                guard let current = isTimed ? set.durationSeconds : set.reps,
                      let previous = previousSets
                          .filter({ ($0.actualWeightValue ?? 0) == weight })
                          .compactMap({ isTimed ? $0.actualDurationSeconds : $0.actualReps })
                          .max(),
                      current > previous else { return nil }
                return (current - previous, weight)
            }
            guard let improvement = improvements.max(by: { $0.amount < $1.amount }) else { return nil }
            let unit = isTimed ? (improvement.amount == 1 ? "second" : "seconds") : (improvement.amount == 1 ? "rep" : "reps")
            let load = improvement.weight > 0 ? " at \(ProgressionService.formatWeight(improvement.weight)) kg" : ""
            return "\(exercise.name): \(improvement.amount) more \(unit)\(load) than last time"
        }
    }

    private func latestCompletedSetLog(for exercise: TrainingExercise) -> ExerciseSetLog? {
        setLogs
            .filter {
                exerciseProgressKey($0.exerciseName) == exerciseProgressKey(exercise.name) &&
                    $0.wasCompleted &&
                    $0.trainingCompletion?.isReverted == false
            }
            .sorted {
                let lhsDate = $0.trainingCompletion?.completedAt ?? .distantPast
                let rhsDate = $1.trainingCompletion?.completedAt ?? .distantPast
                if lhsDate == rhsDate {
                    return $0.setNumber > $1.setNumber
                }
                return lhsDate > rhsDate
            }
            .first
    }

    private func refreshFutureBaselines(after sourceExercise: TrainingExercise, using sourceState: ExerciseExecutionState) {
        for exercise in exercises where exercise.orderIndex > sourceExercise.orderIndex && exerciseProgressKey(exercise.name) == exerciseProgressKey(sourceExercise.name) {
            let currentState = states[exercise.id] ?? initialState(for: exercise)
            guard currentState.completedSets == 0,
                  currentState.extraSets == 0,
                  !currentState.didIncreaseWeight,
                  !currentState.isClosed
            else { continue }

            var updatedState = currentState
            updatedState.actualWeight = sourceState.actualWeight
            updatedState.actualReps = sourceState.actualReps
            updatedState.actualDurationSeconds = sourceState.actualDurationSeconds
            updatedState.usesPlannedSetWeights = false
            states[exercise.id] = updatedState
        }
    }

    private func exerciseProgressKey(_ name: String) -> String {
        ProgressionService.exerciseProgressKey(for: name)
    }

    private func completedSetLogs(for exercise: TrainingExercise) -> [ExerciseSetLog] {
        guard let completedProtocolLog else { return [] }
        return setLogs
            .filter {
                $0.trainingCompletion?.id == completedProtocolLog.id &&
                    exerciseProgressKey($0.exerciseName) == exerciseProgressKey(exercise.name) &&
                    $0.wasCompleted
            }
            .sorted { $0.setNumber < $1.setNumber }
    }

    private func completedSetLogRow(_ log: ExerciseSetLog) -> some View {
        HStack(spacing: 10) {
            Text(log.isExtraSet ? "+\(log.setNumber)" : "\(log.setNumber)")
                .font(.caption.weight(.black))
                .foregroundStyle(.white)
                .frame(width: 34, height: 28)
                .background(log.isExtraSet ? AppTheme.warning.opacity(0.86) : AppTheme.blue.opacity(0.86))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(completedSetPrimaryText(log))
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(completedSetSecondaryText(log))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()

            if log.causedWeightIncrease {
                Image(systemName: "arrow.up.forward")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.warning)
            }

            if log.xpEarned > 0 {
                Text("+\(log.xpEarned) XP")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(AppTheme.warning)
            }
        }
        .padding(10)
        .background(AppTheme.surface.opacity(0.62))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func completedSetPrimaryText(_ log: ExerciseSetLog) -> String {
        let weight = log.actualWeightText.map { "\($0) kg" } ?? "Bodyweight"
        if let reps = log.actualReps {
            return "\(weight) • \(reps) reps"
        }
        if let duration = log.actualDurationSeconds {
            return "\(weight) • \(duration)s"
        }
        return weight
    }

    private func completedSetSecondaryText(_ log: ExerciseSetLog) -> String {
        var parts = [log.isExtraSet ? "Extra set" : "Completed set"]
        if log.pointsEarned > 0 {
            parts.append(String(format: "%.1f pts", log.pointsEarned))
        }
        if log.causedWeightIncrease {
            parts.append("weight increased")
        }
        return parts.joined(separator: " • ")
    }

    private func progress(for exercise: TrainingExercise) -> ExerciseProgress? {
        progressRecords.first { exerciseProgressKey($0.exerciseName) == exerciseProgressKey(exercise.name) }
    }

    private func completeSet(for exercise: TrainingExercise, isExtra: Bool) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        guard !state.isClosed else { return }
        let setNumber = state.completedSets + state.extraSets + 1
        let willBeExtra = isExtra || state.completedSets >= exercise.plannedSets
        if willBeExtra {
            state.extraSets += 1
        } else {
            state.completedSets += 1
        }
        state.setSnapshots.append(
            ExerciseSetSnapshot(
                setNumber: setNumber,
                weight: snapshotWeight(for: exercise, state: state, setNumber: setNumber),
                reps: state.actualReps,
                durationSeconds: state.actualDurationSeconds,
                isExtraSet: willBeExtra
            )
        )
        states[exercise.id] = state
        refreshFutureBaselines(after: exercise, using: state)
        selectedExerciseID = exercise.id
        TrainingDraftStore.markSessionStarted(for: training.id)
        persistWorkoutDraft()
        HapticFeedback.mediumImpact()
        startRest(for: exercise, completedSetNumber: state.completedSets + state.extraSets)
    }

    private func undoLastSet(for exercise: TrainingExercise) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        guard let snapshot = state.setSnapshots.popLast() else { return }
        if snapshot.isExtraSet {
            state.extraSets = max(0, state.extraSets - 1)
        } else {
            state.completedSets = max(0, state.completedSets - 1)
        }
        state.isClosed = false
        states[exercise.id] = state
        selectedExerciseID = exercise.id
        if restTimerContext?.exerciseName == exercise.name, restTimerContext?.completedSetNumber == snapshot.setNumber {
            skipRest()
        }
        persistWorkoutDraft()
    }

    private func closeExercise(_ exercise: TrainingExercise) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        guard state.completedSets >= exercise.plannedSets else { return }
        state.isClosed = true
        states[exercise.id] = state
        if selectedExerciseID == exercise.id {
            selectedExerciseID = nextUnfinishedExercise(after: exercise)?.id
        }
        persistWorkoutDraft()
    }

    private func reopenExercise(_ exercise: TrainingExercise) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        guard state.isClosed else { return }
        state.isClosed = false
        states[exercise.id] = state
        selectedExerciseID = exercise.id
        persistWorkoutDraft()
    }

    private func changeMetrics(for exercise: TrainingExercise, result: ExerciseMetricEditResult) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        var isLargeIncrease = false

        if let newWeight = result.weight {
            let oldWeight = state.actualWeight
                ?? ProgressionService.effectivePlannedWeight(for: exercise, progress: progress(for: exercise))
                ?? 0
            let progress = progress(for: exercise)
            let referenceWeight = ProgressionService.weightProgressionReference(for: exercise, progress: progress)
            state.actualWeight = newWeight
            state.didIncreaseWeight = newWeight != oldWeight
            state.hasWeightProgression = ProgressionService.isWeightProgression(newWeight: newWeight, referenceWeight: referenceWeight)
            state.usesPlannedSetWeights = false

            isLargeIncrease = ProgressionService.weightMultiplier(newWeight: newWeight, referenceWeight: referenceWeight) >= 2.0
        }

        if let durationSeconds = result.durationSeconds {
            state.actualDurationSeconds = durationSeconds
        }

        if let reps = result.reps {
            state.actualReps = reps
        }

        state.hasMetricEdits = true
        states[exercise.id] = state
        refreshFutureBaselines(after: exercise, using: state)
        selectedExerciseID = exercise.id
        persistWorkoutDraft()

        if isLargeIncrease {
            HapticFeedback.warning()
            SystemToastCenter.shared.show(
                SystemToast(
                    title: "Large increase",
                    message: "Keep form controlled on \(exercise.name).",
                    icon: "exclamationmark.triangle.fill",
                    tint: AppTheme.warning
                )
            )
        }
    }

    private func completeProtocol() {
        guard let profile = profiles.first else { return }
        guard canCompleteProtocol else {
            systemMessage = "Complete at least one set for every exercise before finishing this protocol."
            showSystemMessage = true
            return
        }
        guard training.trainingNumber == profile.currentTrainingIndex else {
            systemMessage = "Complete Training \(profile.currentTrainingIndex) next. This protocol is locked."
            showSystemMessage = true
            return
        }
        do {
            // Display-only snapshot for the completion report (level-up banner, session stats).
            let levelBefore = profile.level
            let rankBefore = profile.rankCode
            let sessionDuration = sessionStart.map { Date.now.timeIntervalSince($0) }
            let workoutVolume = sessionVolume
            let workoutSets = totalLoggedSets
            let completedExercises = exercises.filter { (states[$0.id]?.completedSets ?? 0) + (states[$0.id]?.extraSets ?? 0) > 0 }
            let improvements = workoutImprovements(for: completedExercises)
            var exerciseXP = 0
            var progressionBonus = 0
            var messages: [String] = []

            let perfectCompletion = !exercises.isEmpty && exercises.allSatisfy { (states[$0.id]?.completedSets ?? 0) >= $0.plannedSets }
            let completion = TrainingCompletion(trainingProtocol: training, totalXPEarned: 0, baseXPEarned: training.baseXP, exerciseXPEarned: 0, progressionBonusXPEarned: 0, rewardTokensEarned: 0, wasPerfectCompletion: perfectCompletion)
            modelContext.insert(completion)

            for exercise in completedExercises {
                let state = states[exercise.id] ?? initialState(for: exercise)
                let progress = progress(for: exercise) ?? ExerciseProgress(exerciseName: exercise.name)
                if progress.completionsCount == 0 {
                    modelContext.insert(progress)
                }
                let totalSets = state.completedSets + state.extraSets
                let setSnapshots = completedSnapshots(for: exercise, state: state)
                let scoringWeight = setSnapshots.compactMap(\.weight).max() ?? state.actualWeight
                let scoringReps = setSnapshots.compactMap(\.reps).max() ?? state.actualReps
                let scoringDuration = setSnapshots.compactMap(\.durationSeconds).max() ?? state.actualDurationSeconds
                let totalVolume = volume(for: setSnapshots, exercise: exercise)
                let result = ProgressionService.scoreExerciseCompletion(progress: progress, exercise: exercise, completedSets: state.completedSets, extraSets: state.extraSets, weight: scoringWeight, reps: scoringReps, durationSeconds: scoringDuration, didIncreaseWeight: state.hasWeightProgression, totalVolume: totalVolume)
                exerciseXP += result.xp
                let baselineExerciseXP = (min(state.completedSets, exercise.plannedSets) * 10) + (min(state.extraSets, 3) * 12) + (state.completedSets >= exercise.plannedSets ? 20 : 0)
                progressionBonus += max(0, result.xp - baselineExerciseXP)
                messages.append(contentsOf: result.messages.map { "\(exercise.name): \($0)" })
                for snapshot in setSnapshots {
                    modelContext.insert(ExerciseSetLog(trainingCompletion: completion, exerciseName: exercise.name, setNumber: snapshot.setNumber, actualWeightValue: snapshot.weight, actualWeightText: snapshot.weight.map { ProgressionService.formatWeight($0) }, actualReps: snapshot.reps, actualDurationSeconds: snapshot.durationSeconds, wasCompleted: snapshot.setNumber <= totalSets, isExtraSet: snapshot.isExtraSet, causedWeightIncrease: state.hasWeightProgression && snapshot.weight == scoringWeight, pointsEarned: snapshot.isExtraSet ? 1.5 : 1, xpEarned: snapshot.setNumber == 1 ? result.xp : 0))
                }
            }

            let perfectBonus = perfectCompletion ? 25 : 0
            let rawTokens = 1 + (perfectBonus > 0 ? 1 : 0)
            let rawTotalXP = training.baseXP + exerciseXP + perfectBonus
            let settlement = ProgressionService.settleTrainingRewards(for: profile, rawXP: rawTotalXP, rawTokens: rawTokens, wasPerfectCompletion: perfectCompletion)
            completion.totalXPEarned = settlement.finalXP
            completion.exerciseXPEarned = exerciseXP
            completion.progressionBonusXPEarned = progressionBonus + perfectBonus
            completion.rewardTokensEarned = settlement.finalTokens
            if training.trainingNumber == profile.currentTrainingIndex {
                profile.currentTrainingIndex = ProgressionService.nextTrainingIndex(after: training.trainingNumber)
            }
            if settlement.debtPaid > 0 {
                messages.append("[Penalty] \(settlement.debtPaid) reward token paid discipline debt")
            }
            if settlement.disciplineModifierBefore < 1.0 {
                messages.append("[Penalty] XP adjusted by \(Int((settlement.disciplineModifierBefore * 100).rounded()))% discipline modifier")
            }
            modelContext.insert(ActivityLog(type: "trainingCompleted", title: training.title, details: "Strength protocol completed", sourceType: "training", sourceID: completion.id.uuidString, xpDelta: settlement.finalXP, tokenDelta: settlement.finalTokens))
            let questBonus = completeScheduledTrainingQuestIfReady(trainingCompletions: completions + [completion], cardioSessions: cardioSessions)
            if let questBonus {
                messages.append("[Quest] \(questBonus.title): +\(questBonus.xp) XP" + (questBonus.token > 0 ? ", +\(questBonus.token) token" : ""))
            }
            try modelContext.save()
            TrainingDraftStore.remove(for: training.id)
            stopRestServicesIfNeeded()
            HapticFeedback.success()
            result = ProtocolCompletionResult(
                trainingTitle: training.title,
                weekNumber: training.weekNumber,
                totalXP: settlement.finalXP,
                tokenReward: settlement.finalTokens,
                baseXP: training.baseXP,
                exerciseXP: exerciseXP,
                progressionBonus: progressionBonus,
                perfectBonus: perfectBonus,
                questBonusXP: questBonus?.xp ?? 0,
                questTokenReward: questBonus?.token ?? 0,
                highlights: messages,
                improvements: improvements,
                levelBefore: levelBefore,
                levelAfter: profile.level,
                rankBefore: rankBefore,
                rankAfter: profile.rankCode,
                currentXP: profile.currentXP,
                xpNeeded: ProgressionService.xpNeeded(for: profile.level),
                sessionDuration: sessionDuration,
                totalVolume: workoutVolume,
                totalSets: workoutSets,
                wasPerfect: perfectCompletion
            )
        } catch {
            modelContext.rollback()
            systemMessage = "Training could not be saved. Your workout draft is still available. \(error.localizedDescription)"
            showSystemMessage = true
        }
    }

    private func completeScheduledTrainingQuestIfReady(trainingCompletions updatedTrainingCompletions: [TrainingCompletion], cardioSessions updatedCardioSessions: [CardioSession]) -> QuestCompletionResult? {
        guard let profile = profiles.first else { return nil }
        let quest = dailyQuests.first { $0.title == ProgressionService.scheduledMandatoryTrainingQuestTitle }
        guard ProgressionService.shouldCompleteScheduledTrainingQuest(
            protocols: allProtocols,
            trainingCompletions: updatedTrainingCompletions,
            cardioSessions: updatedCardioSessions,
            quest: quest,
            questCompletions: questCompletions
        ), let quest else { return nil }

        ProgressionService.addXP(to: profile, xp: quest.xpReward, tokens: quest.tokenReward)
        let completion = DailyQuestCompletion(dailyQuest: quest, xpEarned: quest.xpReward, tokenEarned: quest.tokenReward)
        modelContext.insert(completion)
        modelContext.insert(ActivityLog(type: "questCompleted", title: quest.title, details: "Automatic weekly scheduled training quest", sourceType: "quest", sourceID: completion.id.uuidString, xpDelta: quest.xpReward, tokenDelta: quest.tokenReward))
        return QuestCompletionResult(title: quest.title, xp: quest.xpReward, token: quest.tokenReward)
    }

    private func completedSnapshots(for exercise: TrainingExercise, state: ExerciseExecutionState) -> [ExerciseSetSnapshot] {
        let totalSets = state.completedSets + state.extraSets
        let snapshots = state.setSnapshots.filter { $0.setNumber <= totalSets }.sorted { $0.setNumber < $1.setNumber }
        guard snapshots.count == totalSets else {
            return (1 ... max(totalSets, 1)).map { setNumber in
                ExerciseSetSnapshot(
                    setNumber: setNumber,
                    weight: snapshotWeight(for: exercise, state: state, setNumber: setNumber),
                    reps: state.actualReps,
                    durationSeconds: state.actualDurationSeconds,
                    isExtraSet: setNumber > exercise.plannedSets
                )
            }
        }
        return snapshots
    }

    private func snapshotWeight(for exercise: TrainingExercise, state: ExerciseExecutionState, setNumber: Int) -> Double? {
        if state.usesPlannedSetWeights {
            return plannedWeight(for: exercise, setNumber: setNumber) ?? state.actualWeight
        }
        return state.actualWeight ?? plannedWeight(for: exercise, setNumber: setNumber)
    }

    private func plannedWeight(for exercise: TrainingExercise, setNumber: Int) -> Double? {
        ProgressionService.effectivePlannedWeight(
            for: exercise,
            progress: progress(for: exercise),
            setNumber: setNumber
        )
    }

    private func planDescription(for exercise: TrainingExercise) -> String {
        let weight = WeightDisplay.text(ProgressionService.effectivePlannedWeightText(
            for: exercise,
            progress: progress(for: exercise)
        ))
        let target = exercise.plannedDurationSeconds.map { "\($0)s" } ?? exercise.plannedRepsText
        return "Planned: \(weight) • \(target) • \(exercise.plannedSets) sets • RPE \(exercise.plannedRPE)"
    }

    private func volume(for snapshots: [ExerciseSetSnapshot], exercise: TrainingExercise) -> Double? {
        if exercise.progressionType == "duration" {
            if ProgressionService.metricInputSupport(for: exercise, progress: progress(for: exercise)).includesWeight {
                let weightedDurations = snapshots.compactMap { snapshot -> Double? in
                    guard let weight = snapshot.weight, let duration = snapshot.durationSeconds else { return nil }
                    return weight * Double(duration)
                }
                if !weightedDurations.isEmpty {
                    return weightedDurations.reduce(0, +)
                }
            }
            let durations = snapshots.compactMap(\.durationSeconds)
            guard !durations.isEmpty else { return nil }
            return Double(durations.reduce(0, +))
        }
        if exercise.progressionType == "bodyweight" {
            let reps = snapshots.compactMap(\.reps)
            guard !reps.isEmpty else { return nil }
            return Double(reps.reduce(0, +))
        }
        let setVolumes = snapshots.compactMap { snapshot -> Double? in
            guard let weight = snapshot.weight, let reps = snapshot.reps else { return nil }
            return weight * Double(reps)
        }
        guard !setVolumes.isEmpty else { return nil }
        return setVolumes.reduce(0, +)
    }
}
