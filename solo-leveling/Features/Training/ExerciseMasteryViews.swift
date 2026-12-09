import Charts
import SwiftData
import SwiftUI

private struct ExerciseCatalogEntry: Identifiable {
    let exercise: TrainingExercise
    let appearances: [TrainingExercise]
    let progress: ExerciseProgress?

    var id: String {
        ProgressionService.exerciseProgressKey(for: exercise.name)
    }
}

struct ExerciseProgressionView: View {
    @Query(sort: \TrainingExercise.name) private var exercises: [TrainingExercise]
    @Query(sort: \ExerciseProgress.exerciseXP, order: .reverse) private var progressRecords: [ExerciseProgress]
    @State private var searchText = ""
    @Environment(\.dynamicTypeSize) private var typeSize

    private var searchQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var entries: [ExerciseCatalogEntry] {
        let query = searchQuery
        let grouped = Dictionary(grouping: exercises) {
            ProgressionService.exerciseProgressKey(for: $0.name)
        }

        return grouped.compactMap { key, appearances in
            let orderedAppearances = appearances.sorted(by: exercisePlanOrder)
            guard let representative = orderedAppearances.first else { return nil }
            let progress = progressRecords.first {
                ProgressionService.exerciseProgressKey(for: $0.exerciseName) == key
            }
            return ExerciseCatalogEntry(
                exercise: representative,
                appearances: orderedAppearances,
                progress: progress
            )
        }
        .filter {
            query.isEmpty ||
                $0.exercise.name.localizedCaseInsensitiveContains(query) ||
                $0.exercise.muscleGroupTags.localizedCaseInsensitiveContains(query)
        }
        .sorted {
            let leftTracked = $0.progress?.completionsCount ?? 0
            let rightTracked = $1.progress?.completionsCount ?? 0
            if (leftTracked > 0) != (rightTracked > 0) {
                return leftTracked > 0
            }
            return $0.exercise.name.localizedCaseInsensitiveCompare($1.exercise.name) == .orderedAscending
        }
    }

    private var totalExerciseXP: Int {
        progressRecords.reduce(0) { $0 + $1.exerciseXP }
    }

    var body: some View {
        let catalog = entries
        let metricsLayout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AppTheme.Spacing.s))
            : AnyLayout(HStackLayout(alignment: .top, spacing: AppTheme.Spacing.s))

        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
                if searchQuery.isEmpty, !catalog.isEmpty {
                    let trackedCount = catalog.filter { ($0.progress?.completionsCount ?? 0) > 0 }.count
                    metricsLayout {
                        StatTile(value: "\(trackedCount)/\(catalog.count)", label: "Tracked", icon: "dumbbell.fill", tint: AppTheme.strength)
                        StatTile(value: totalExerciseXP.formatted(.number.notation(.compactName)), label: "Mastery XP", icon: "bolt.fill", tint: AppTheme.purple)
                        StatTile(value: "\(progressRecords.filter { $0.bestWeightValue != nil }.count)", label: "Load PRs", icon: "trophy.fill", tint: AppTheme.rankGold)
                    }
                }

                if catalog.isEmpty {
                    if searchQuery.isEmpty {
                        ContentUnavailableView("No exercises", systemImage: "dumbbell")
                    } else {
                        ContentUnavailableView.search(text: searchQuery)
                    }
                }

                ForEach(catalog) { entry in
                    NavigationLink {
                        ExerciseProgressDetailView(entry: entry)
                    } label: {
                        ExerciseProgressCard(entry: entry)
                    }
                    .buttonStyle(HunterPressStyle(scale: 0.985))
                }
            }
            .hunterScreenPadding()
        }
        .scrollIndicators(.hidden)
        .searchable(text: $searchText, prompt: "Exercise or muscle group")
        .hunterDetailScreen(title: "Exercise Mastery", subtitle: "Ranks, targets and records")
    }

    private func exercisePlanOrder(_ lhs: TrainingExercise, _ rhs: TrainingExercise) -> Bool {
        let lhsTraining = lhs.trainingProtocol?.trainingNumber ?? .max
        let rhsTraining = rhs.trainingProtocol?.trainingNumber ?? .max
        return lhsTraining == rhsTraining ? lhs.orderIndex < rhs.orderIndex : lhsTraining < rhsTraining
    }
}

private struct ExerciseProgressCard: View {
    let entry: ExerciseCatalogEntry

    private var mastery: ExerciseMasteryProgress {
        ProgressionService.exerciseMasteryProgress(for: entry.progress?.exerciseXP ?? 0)
    }

    private var tint: Color {
        AppTheme.rankTint(mastery.rankCode)
    }

    private var isTracked: Bool {
        (entry.progress?.completionsCount ?? 0) > 0
    }

    private var targetText: String {
        let exercise = entry.exercise
        let weight = WeightDisplay.text(ProgressionService.effectivePlannedWeightText(for: exercise, progress: entry.progress))
        let target = exercise.plannedDurationSeconds.map { "\($0) sec" } ?? "\(exercise.plannedRepsText) reps"
        return weight.isEmpty ? target : "\(target) · \(weight)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                if isTracked {
                    RankChip(rankCode: mastery.rankCode, size: 34)
                } else {
                    IconBadge(systemImage: "dumbbell", tint: AppTheme.textSecondary, size: 34)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.exercise.name)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(entry.exercise.muscleGroupTags.replacingOccurrences(of: ",", with: " · ").capitalized)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(targetText)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(AppTheme.strength)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .accessibilityHidden(true)
            }

            if isTracked {
                masteryBar(mastery, tint: tint)
            } else {
                Text("No workouts logged")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .hunterPanel(tint: isTracked ? tint : AppTheme.locked)
    }
}

/// One completed session of an exercise, derived from its set logs.
private struct ExerciseSessionPoint: Identifiable {
    let id: UUID
    let date: Date
    let topWeight: Double?
    let topReps: Int?
    let topDuration: Int?
}

private struct ExerciseProgressDetailView: View {
    fileprivate let entry: ExerciseCatalogEntry
    @Query private var setLogs: [ExerciseSetLog]
    @Environment(\.dynamicTypeSize) private var typeSize

    private var progress: ExerciseProgress? {
        entry.progress
    }

    private var mastery: ExerciseMasteryProgress {
        ProgressionService.exerciseMasteryProgress(for: progress?.exerciseXP ?? 0)
    }

    private var tint: Color {
        AppTheme.rankTint(mastery.rankCode)
    }

    private var sessionPoints: [ExerciseSessionPoint] {
        let key = ProgressionService.exerciseProgressKey(for: entry.exercise.name)
        let logs = setLogs.filter {
            $0.wasCompleted &&
                $0.trainingCompletion?.isReverted == false &&
                ProgressionService.exerciseProgressKey(for: $0.exerciseName) == key
        }
        let grouped = Dictionary(grouping: logs) { $0.trainingCompletion?.id ?? UUID() }
        return grouped.compactMap { id, logs -> ExerciseSessionPoint? in
            guard let date = logs.first?.trainingCompletion?.completedAt else { return nil }
            return ExerciseSessionPoint(
                id: id,
                date: date,
                topWeight: logs.compactMap(\.actualWeightValue).max(),
                topReps: logs.compactMap(\.actualReps).max(),
                topDuration: logs.compactMap(\.actualDurationSeconds).max()
            )
        }
        .sorted { $0.date < $1.date }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                detailHeader
                currentTargetSection
                trendChart(for: sessionPoints)
                recordsSection
                protocolSection
            }
            .hunterScreenPadding()
        }
        .scrollIndicators(.hidden)
        .hunterDetailScreen(title: entry.exercise.name)
    }

    private var detailHeader: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 16))
        return layout {
            RankEmblem(rankCode: mastery.rankCode, size: 76)
            VStack(alignment: .leading, spacing: 6) {
                SystemLabel(text: "Exercise mastery", tint: tint)
                Text("\(mastery.rankCode)-Rank")
                    .font(.hudTitle)
                    .foregroundStyle(AppTheme.textPrimary)
                Text("\(progress?.exerciseXP ?? 0) XP · \(progress?.completionsCount ?? 0) completions")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                masteryBar(mastery, tint: tint)
            }
        }
        .hunterPanel(tint: tint, emphasis: .hero, padding: 18)
    }

    @ViewBuilder
    private func trendChart(for sessions: [ExerciseSessionPoint]) -> some View {
        let usesWeight = sessions.contains { $0.topWeight != nil }
        let usesDuration = !usesWeight && sessions.contains { $0.topDuration != nil }
        let unit = usesWeight ? "kg" : usesDuration ? "s" : "reps"
        let metric: (ExerciseSessionPoint) -> Double? = { session in
            if usesWeight {
                return session.topWeight
            }
            if usesDuration {
                return session.topDuration.map(Double.init)
            }
            return session.topReps.map(Double.init)
        }
        let points = Array(sessions.filter { metric($0) != nil }.suffix(20))
        if points.count >= 2 {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: usesWeight ? "Heaviest set" : usesDuration ? "Longest hold" : "Most reps per set", subtitle: "Last \(points.count) recorded values", tint: AppTheme.strength)
                Chart(points) { point in
                    if let value = metric(point) {
                        AreaMark(x: .value("Date", point.date), y: .value(unit, value))
                            .foregroundStyle(LinearGradient(colors: [AppTheme.strength.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom))
                            .interpolationMethod(.monotone)
                        LineMark(x: .value("Date", point.date), y: .value(unit, value))
                            .foregroundStyle(AppTheme.strength)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .interpolationMethod(.monotone)
                        PointMark(x: .value("Date", point.date), y: .value(unit, value))
                            .foregroundStyle(AppTheme.strength)
                            .symbolSize(30)
                    }
                }
                .chartYAxisLabel(unit)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: typeSize.isAccessibilitySize ? 2 : 4)) { _ in
                        AxisGridLine().foregroundStyle(AppTheme.hairline)
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine().foregroundStyle(AppTheme.hairline)
                        AxisValueLabel().foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .frame(height: 180)
                .hunterPanel(tint: AppTheme.strength, padding: 14)
            }
        }
    }

    private var currentTargetSection: some View {
        let exercise = entry.exercise
        let load = WeightDisplay.text(ProgressionService.effectivePlannedWeightText(for: exercise, progress: progress))
        let target = exercise.plannedDurationSeconds.map { "\($0) sec" } ?? "\(exercise.plannedRepsText) reps"
        return VStack(alignment: .leading, spacing: 8) {
            SystemLabel(text: exercise.trainingProtocol?.title ?? "Training target", tint: AppTheme.cyan, icon: "scope")
            Text(load.isEmpty ? target : "\(target) · \(load)")
                .font(.title3.weight(.semibold).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if let suggestion = progress?.suggestedNextWeightText {
                Label("Suggested load · \(suggestion)", systemImage: "arrow.up.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: AppTheme.cyan)
    }

    private var recordsSection: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize.isAccessibilitySize ? 1 : 2)
        return VStack(alignment: .leading, spacing: 12) {
            SystemLabel(text: "Personal records", tint: AppTheme.rankGold, icon: "trophy.fill")
            if let progress, progress.completionsCount > 0 {
                LazyVGrid(columns: columns, spacing: 10) {
                    if let weight = progress.bestWeightValue {
                        recordMetric("Best weight", value: "\(ProgressionService.formatWeight(weight)) kg", icon: "scalemass.fill")
                    }
                    if let weight = progress.lastUsedWeightValue {
                        recordMetric("Last weight", value: "\(ProgressionService.formatWeight(weight)) kg", icon: "clock.arrow.circlepath")
                    }
                    if let reps = progress.bestReps {
                        recordMetric("Best reps", value: "\(reps)", icon: "repeat")
                    }
                    recordMetric("Best sets", value: "\(progress.bestCompletedSets)", icon: "square.stack.3d.up.fill")
                    if let duration = progress.bestDurationSeconds {
                        recordMetric("Best duration", value: "\(duration) sec", icon: "timer")
                    }
                    if let volume = progress.bestVolume {
                        recordMetric("Best volume", value: WeightDisplay.volume(volume), icon: "chart.bar.fill")
                    }
                }
                if let reason = progress.lastProgressionReason {
                    Label(reason, systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.warning)
                }
            } else {
                Text("Records appear after you log this exercise in a workout.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: AppTheme.rankGold)
    }

    private var protocolSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SystemLabel(text: "Training plan", tint: AppTheme.blue, icon: "list.clipboard.fill")
            ForEach(Array(entry.appearances.enumerated()), id: \.element.id) { index, exercise in
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                    : AnyLayout(HStackLayout(spacing: 8))
                layout {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.trainingProtocol?.title ?? "Training")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("\(exercise.plannedRepsText) · \(exercise.plannedSets) sets · RPE \(exercise.plannedRPE)")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(WeightDisplay.text(ProgressionService.effectivePlannedWeightText(for: exercise, progress: progress)))
                        .font(.caption.weight(.heavy).monospacedDigit())
                        .foregroundStyle(AppTheme.cyan)
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
                if index < entry.appearances.count - 1 {
                    Divider().overlay(AppTheme.hairline)
                }
            }
        }
        .hunterPanel(tint: AppTheme.blue)
    }

    private func recordMetric(_ title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
            Text(value)
                .font(.body.weight(.semibold).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: AppTheme.rankGold, emphasis: .inset, padding: 10)
        .accessibilityElement(children: .combine)
    }
}

private func masteryBar(_ mastery: ExerciseMasteryProgress, tint: Color) -> some View {
    VStack(alignment: .leading, spacing: 5) {
        HunterProgressBar(progress: mastery.progress, tint: tint, height: 6)
            .accessibilityHidden(true)
        Text(mastery.requiredXP.map { "\(max($0 - mastery.earnedXP, 0)) XP to next rank" } ?? "S-Rank mastery")
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(AppTheme.textSecondary)
    }
}
