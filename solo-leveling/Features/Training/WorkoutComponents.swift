import SwiftData
import SwiftUI

enum WorkoutPresentation {
    case push
    case modal
}

/// Quick metric change coming from the inline steppers.
enum MetricAdjustment {
    case weight(Double)
    case duration(Int)
    case reps(Int)
}

/// One row of an exercise's set table.
struct WorkoutSetRow: Identifiable {
    enum Status {
        case done
        case current
        case upcoming
    }

    let setNumber: Int
    let label: String
    let isExtra: Bool
    let targetText: String
    let resultText: String?
    let status: Status

    var id: Int {
        setNumber
    }
}

// MARK: - HUD

struct WorkoutHUD: View {
    let sessionStart: Date?
    let completedSets: Int
    let plannedSets: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))

        VStack(alignment: .leading, spacing: 9) {
            layout {
                Text("\(completedSets) of \(plannedSets) sets logged")
                    .font(.footnote.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let sessionStart {
                    Text(timerInterval: sessionStart ... Date.distantFuture, countsDown: false)
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            ProgressView(value: Double(completedSets), total: Double(max(plannedSets, 1)))
                .tint(AppTheme.cyan)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 2)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Exercise card

struct WorkoutExerciseCard: View {
    let index: Int
    let totalExercises: Int
    let exercise: TrainingExercise
    let progress: ExerciseProgress?
    let state: ExerciseExecutionState
    let isSelected: Bool
    let setRows: [WorkoutSetRow]
    let previousSummary: String?
    let currentWeight: Double?
    let guide: ExerciseGuide?
    let isGuideExpanded: Bool
    let onSelect: () -> Void
    let onEditMetrics: (WorkoutMetricField) -> Void
    let onAdjust: (MetricAdjustment) -> Void
    let onApplySuggestion: (Double) -> Void
    let onUndoLastSet: () -> Void
    let onClose: () -> Void
    let onReopen: () -> Void
    let onToggleGuide: () -> Void
    @State private var showSetLog = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var metricSupport: ExerciseMetricInputSupport {
        ExerciseMetricEditContext.workoutSupport(for: exercise, progress: progress)
    }

    private var isPlannedComplete: Bool {
        state.completedSets >= exercise.plannedSets
    }

    private var weightStep: Double {
        exercise.progressionType == "unilateral" ? 1 : 2.5
    }

    private var canUndoLastSet: Bool {
        !state.setSnapshots.isEmpty
    }

    private var isFocused: Bool {
        isSelected || isGuideExpanded
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            if isGuideExpanded, let guide {
                ExerciseIntelPanel(guide: guide)
            } else if state.isClosed {
                Button(action: onReopen) {
                    Label("Reopen exercise", systemImage: "lock.open")
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.cyan)
                .accessibilityLabel("Reopen \(exercise.name) for today")
                .accessibilityIdentifier("exerciseReopen-\(exercise.orderIndex)")
            } else if isSelected {
                expandedContent
            }
        }
        .hunterPanel(tint: isFocused ? AppTheme.cyan : AppTheme.textMuted, padding: isFocused ? 16 : 12)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("exerciseCard-\(exercise.orderIndex)")
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 6) {
            if isFocused || state.isClosed {
                exerciseTitle
            } else {
                Button(action: onSelect) {
                    exerciseTitle
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Focuses this exercise for logging")
            }

            Button(action: onToggleGuide) {
                Image(systemName: isGuideExpanded ? "xmark" : "book")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(AppTheme.cyan)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isGuideExpanded ? "Close guide for \(exercise.name)" : "Exercise guide for \(exercise.name)")
            .accessibilityIdentifier("exerciseGuide-\(exercise.orderIndex)")
        }
    }

    private var exerciseTitle: some View {
        VStack(alignment: .leading, spacing: 5) {
            if isFocused {
                Text("Exercise \(index) of \(totalExercises)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.cyan)
            }
            Text(exercise.name)
                .font(isFocused ? .title2.weight(.semibold) : .headline)
                .foregroundStyle(AppTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(isFocused ? .isHeader : [])
            Text(isFocused ? planLine : "\(state.completedSets) of \(exercise.plannedSets) planned sets")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
    }

    private var planLine: String {
        let target = exercise.plannedDurationSeconds.map { "\($0)s" } ?? "\(exercise.plannedRepsText) reps"
        return "\(exercise.plannedSets) sets · \(target) · RPE \(exercise.plannedRPE)"
    }

    private var expandedContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            loadControls

            if let previousSummary {
                Label("Last session · \(previousSummary)", systemImage: "clock.arrow.circlepath")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !exercise.notes.isEmpty {
                Text(exercise.notes)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if canUndoLastSet || isPlannedComplete {
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                    : AnyLayout(HStackLayout(spacing: 16))
                layout {
                    if canUndoLastSet {
                        utilityButton("Undo last set", icon: "arrow.uturn.backward", identifier: "exerciseUndo-\(exercise.orderIndex)", action: onUndoLastSet)
                    }
                    if isPlannedComplete {
                        utilityButton("Close exercise", icon: "lock", identifier: "exerciseClose-\(exercise.orderIndex)", action: onClose)
                    }
                }
            }

            Divider().overlay(AppTheme.hairline)
            DisclosureGroup(isExpanded: $showSetLog) {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(setRows) { row in
                        SetTableRow(row: row)
                    }
                }
                .padding(.top, 6)
            } label: {
                let loggedSets = state.completedSets + state.extraSets
                Text(loggedSets > 0 ? "Set log · \(loggedSets) logged" : "Set plan")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(minHeight: 44, alignment: .leading)
            }
            .tint(AppTheme.cyan)
        }
    }

    private func suggestionRow(text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Suggested load · \(text)")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
            if metricSupport.includesWeight,
               let value = progress?.suggestedNextWeightValue,
               value != currentWeight
            {
                utilityButton("Apply load", icon: "checkmark", identifier: "exerciseApplySuggestion-\(exercise.orderIndex)") {
                    onApplySuggestion(value)
                }
            }
        }
    }

    private var loadControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            setHeading

            if metricSupport.includesWeight {
                MetricStepper(
                    value: currentWeight.map { "\(ProgressionService.formatWeight($0)) kg" } ?? "—",
                    label: "Weight",
                    decrease: "Decrease weight",
                    increase: "Increase weight",
                    canDecrement: (currentWeight ?? 0) > 0,
                    onDecrement: { onAdjust(.weight(-weightStep)) },
                    onIncrement: { onAdjust(.weight(weightStep)) },
                    onTapValue: { onEditMetrics(.weight) }
                )
            }
            if metricSupport.includesDuration {
                let seconds = state.actualDurationSeconds ?? exercise.plannedDurationSeconds ?? 0
                MetricStepper(
                    value: "\(seconds) sec",
                    label: "Duration",
                    decrease: "Decrease duration",
                    increase: "Increase duration",
                    canDecrement: seconds > 5,
                    onDecrement: { onAdjust(.duration(-5)) },
                    onIncrement: { onAdjust(.duration(5)) },
                    onTapValue: { onEditMetrics(.duration) }
                )
            }
            if metricSupport.includesReps {
                let reps = state.actualReps ?? exercise.plannedRepsMax ?? exercise.plannedRepsMin ?? 0
                MetricStepper(
                    value: "\(reps)",
                    label: "Reps",
                    decrease: "Decrease reps",
                    increase: "Increase reps",
                    canDecrement: reps > 1,
                    onDecrement: { onAdjust(.reps(-1)) },
                    onIncrement: { onAdjust(.reps(1)) },
                    onTapValue: { onEditMetrics(.reps) }
                )
            }
            if let suggestion = progress?.suggestedNextWeightText {
                suggestionRow(text: suggestion)
            }
        }
    }

    private var setHeading: some View {
        Text(isPlannedComplete ? "Extra set \(state.extraSets + 1)" : "Set \(state.completedSets + 1) of \(exercise.plannedSets)")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AppTheme.textPrimary)
            .accessibilityIdentifier("workoutCurrentSet")
    }

    private func utilityButton(_ title: String, icon: String, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.cyan)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

private struct MetricStepper: View {
    let value: String
    let label: String
    let decrease: String
    let increase: String
    let canDecrement: Bool
    let onDecrement: () -> Void
    let onIncrement: () -> Void
    let onTapValue: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        layout {
            Button(action: onTapValue) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.textSecondary)
                    HStack(spacing: 5) {
                        Text(value)
                            .font(.metric(.title3, weight: .bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Image(systemName: "pencil")
                            .font(.caption)
                            .foregroundStyle(AppTheme.cyan)
                            .accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityHint("Opens exact value entry")

            HStack(spacing: 2) {
                stepButton("minus", label: decrease, action: onDecrement)
                    .opacity(canDecrement ? 1 : 0.4)
                    .disabled(!canDecrement)
                stepButton("plus", label: increase, action: onIncrement)
            }
        }
        .padding(.leading, 10)
        .padding(.vertical, 3)
        .background(AppTheme.abyss, in: RoundedRectangle(cornerRadius: AppTheme.Radius.tile))
    }

    private func stepButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.cyan)
                .padding(8)
                .background(AppTheme.surface, in: Circle())
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

private struct SetTableRow: View {
    let row: WorkoutSetRow
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        layout {
            Text(row.isExtra ? "Extra \(row.label)" : "Set \(row.label)")
                .font(.subheadline.weight(.semibold))
            Text(row.resultText ?? row.targetText)
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(AppTheme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if row.status == .done {
                Image(systemName: "checkmark")
                    .foregroundStyle(AppTheme.success)
                    .accessibilityLabel("Logged")
            } else if row.status == .current {
                Text("Next")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.cyan)
            }
        }
        .foregroundStyle(AppTheme.textPrimary)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Guide

struct ExerciseIntelPanel: View {
    let guide: ExerciseGuide
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let factsLayout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        VStack(alignment: .leading, spacing: 12) {
            factsLayout {
                Label("Exercise Intel", systemImage: "info.circle.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.cyan)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(guide.source)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            factsLayout {
                infoBlock(title: "Equipment", icon: "dumbbell.fill", tint: AppTheme.cyan, text: guide.equipment)
                infoBlock(title: "Muscles", icon: "scope", tint: AppTheme.purple, text: guide.targetMuscles)
            }

            guideSection(title: "How To", icon: "list.number", tint: AppTheme.blue, lines: guide.howTo, numbered: true)
            guideSection(title: "Avoid", icon: "exclamationmark.triangle.fill", tint: AppTheme.warning, lines: guide.commonMistakes, numbered: false)
            guideSection(title: "Trainer Note", icon: "quote.opening", tint: AppTheme.success, lines: [guide.trainerNotes], numbered: false)
        }
        .hunterPanel(tint: AppTheme.cyan, emphasis: .inset, padding: 12)
    }

    private func infoBlock(title: String, icon: String, tint: Color, text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(tint.opacity(0.08)))
    }

    private func guideSection(title: String, icon: String, tint: Color, lines: [String], numbered: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(lines.filter { !$0.isEmpty }.enumerated()), id: \.offset) { index, line in
                HStack(alignment: .top, spacing: 8) {
                    if numbered {
                        Text("\(index + 1)")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundStyle(tint)
                            .frame(width: 16, height: 16)
                            .background(Circle().fill(tint.opacity(0.15)))
                    } else {
                        Circle()
                            .fill(tint)
                            .frame(width: 5, height: 5)
                            .padding(.top, 6)
                            .frame(width: 16)
                            .accessibilityHidden(true)
                    }
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

// MARK: - Docks

struct SetActionDock: View {
    var title: String?
    var subtitle: String?
    let primaryTitle: String
    let primaryIcon: String
    let primaryIdentifier: String
    let onPrimary: () -> Void
    var rest: WorkoutRestControls?
    var secondaryTitle: String?
    var secondaryIdentifier: String?
    var onSecondary: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let rest {
                rest
                Divider().overlay(AppTheme.hairline)
            }
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 3))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            layout {
                if let title {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .layoutPriority(1)
                }

                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            .frame(maxWidth: .infinity, alignment: .leading)

            PrimaryActionButton(title: primaryTitle, systemImage: primaryIcon, action: onPrimary)
                .accessibilityIdentifier(primaryIdentifier)

            if let secondaryTitle, let onSecondary {
                Button(secondaryTitle, action: onSecondary)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.cyan)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(secondaryIdentifier ?? "")
            }
        }
        .padding(12)
        .background(
            AppTheme.surface,
            in: RoundedRectangle(cornerRadius: AppTheme.Radius.hero)
        )
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.Radius.hero)
                .strokeBorder(AppTheme.hairline, lineWidth: 1)
                .allowsHitTesting(false)
        }
    }
}

struct WorkoutRestControls: View {
    let context: RestTimerContext
    let onAdjust: (TimeInterval) -> Void
    let onSkip: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 10))

        layout {
            HStack(spacing: 6) {
                Text("Rest")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                Text(timerInterval: context.startedAt ... context.endsAt, countsDown: true)
                    .font(.metric(.title2, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .accessibilityIdentifier("workoutRestTimerCountdown")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            HStack(spacing: 3) {
                restButton("−15", label: "Subtract 15 seconds") { onAdjust(-15) }
                restButton("+15", label: "Add 15 seconds") { onAdjust(15) }
                Button("Skip", action: onSkip)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.cyan)
                    .padding(.horizontal, 8)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
                    .accessibilityLabel("Skip rest")
                    .accessibilityIdentifier("skipRestButton")
            }
        }
    }

    private func restButton(_ title: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(AppTheme.textSecondary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
