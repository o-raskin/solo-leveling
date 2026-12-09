import SwiftUI

struct ExerciseMetricEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    let context: ExerciseMetricEditContext
    let onSave: (ExerciseMetricEditResult) -> Void
    @State private var text = ""
    @FocusState private var isFocused: Bool

    private var label: String {
        switch context.initialField {
        case .weight: "Weight (kg)"
        case .reps: "Reps"
        case .duration: "Duration (seconds)"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                    Text(context.exercise.name)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)

                    metricInput

                    Text("Changes apply to the remaining sets for this exercise.")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(AppTheme.Spacing.l)
            }
            .scrollDismissesKeyboard(.interactively)
            .hunterDetailScreen(title: "Edit set")
            .onAppear {
                text = initialText
                isFocused = true
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        HapticFeedback.lightImpact()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(changes == nil)
                        .accessibilityIdentifier("saveMetricsButton")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Hide keyboard") { isFocused = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(AppTheme.abyss)
    }

    private var initialText: String {
        switch context.initialField {
        case .weight: context.currentWeight.map { String($0) } ?? ""
        case .duration: context.currentDurationSeconds.map(String.init) ?? ""
        case .reps: context.currentReps.map(String.init) ?? ""
        }
    }

    private var input: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var weight: Double? {
        WorkoutMetricInput.weight(text)
    }

    private var count: Int? {
        WorkoutMetricInput.count(text)
    }

    private var error: String? {
        guard !input.isEmpty else { return nil }
        switch context.initialField {
        case .weight: return weight == nil ? "Enter a valid weight of 0 kg or more." : nil
        case .duration: return count == nil ? "Enter a positive whole number of seconds." : nil
        case .reps: return count == nil ? "Enter a positive whole number of reps." : nil
        }
    }

    private var changes: ExerciseMetricEditResult? {
        switch context.initialField {
        case .weight:
            guard let weight, weight != context.currentWeight else { return nil }
            return ExerciseMetricEditResult(weight: weight, durationSeconds: nil, reps: nil)
        case .duration:
            guard let count, count != context.currentDurationSeconds else { return nil }
            return ExerciseMetricEditResult(weight: nil, durationSeconds: count, reps: nil)
        case .reps:
            guard let count, count != context.currentReps else { return nil }
            return ExerciseMetricEditResult(weight: nil, durationSeconds: nil, reps: count)
        }
    }

    private func save() {
        guard let changes else { return }
        isFocused = false
        onSave(changes)
        dismiss()
    }

    private var metricInput: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.textSecondary)
                .accessibilityHidden(true)
            TextField("Current value", text: $text)
                .keyboardType(context.initialField == .weight ? .decimalPad : .numberPad)
                .focused($isFocused)
                .font(.title2.weight(.semibold).monospacedDigit())
                .textFieldStyle(.plain)
                .foregroundStyle(AppTheme.textPrimary)
                .frame(minHeight: 44)
                .accessibilityLabel(label)
                .accessibilityIdentifier("workoutExactMetricInput")
            if let error {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .hunterPanel(tint: error == nil ? AppTheme.cyan : AppTheme.warning, emphasis: isFocused ? .active : .standard, padding: 12)
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
    }
}
