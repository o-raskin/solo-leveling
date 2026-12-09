import SwiftData
import SwiftUI

struct StrengthHistoryDetailView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.modelContext) private var modelContext
    let completion: TrainingCompletion
    let setLogs: [ExerciseSetLog]
    @State private var editDrafts: [StrengthSetEditDraft] = []
    @State private var showEditSheet = false
    @State private var correctionMessage: String?

    private var groupedLogs: [(name: String, logs: [ExerciseSetLog])] {
        Dictionary(grouping: setLogs, by: \.exerciseName)
            .map { (name: $0.key, logs: $0.value.sorted { $0.setNumber < $1.setNumber }) }
            .sorted { $0.name < $1.name }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                ResultHeroCard(
                    title: completion.trainingProtocol?.title ?? "Strength Training",
                    subtitle: completion.completedAt.formatted(date: .complete, time: .shortened),
                    icon: "figure.strengthtraining.traditional",
                    tint: completion.isReverted ? AppTheme.locked : AppTheme.strength,
                    eyebrow: completion.isReverted ? "Rolled back" : (completion.wasPerfectCompletion ? "Perfect completion" : "Gate cleared")
                )

                metricsLayout {
                    StatTile(value: "+\(completion.totalXPEarned)", label: completion.isReverted ? "Original XP" : "Total XP", icon: "bolt.fill", tint: AppTheme.purple)
                    StatTile(value: "+\(completion.rewardTokensEarned)", label: completion.isReverted ? "Original tokens" : "Tokens", icon: "hexagon.fill", tint: AppTheme.rankGold)
                    StatTile(value: volumeText, label: "Volume", icon: "scalemass.fill", tint: AppTheme.strength)
                }

                if !completion.isReverted, !editableLogs.isEmpty {
                    SecondaryActionButton(title: "Edit Logged Sets", systemImage: "slider.horizontal.3", tint: AppTheme.warning) {
                        editDrafts = editableLogs
                            .sorted { $0.setNumber < $1.setNumber }
                            .map { StrengthSetEditDraft(log: $0) }
                        showEditSheet = true
                    }
                    .accessibilityIdentifier("editLoggedSetsButton")
                }

                if let correctionMessage {
                    Label(correctionMessage, systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.success)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .hunterPanel(tint: AppTheme.success, padding: 12)
                }

                ResultSectionCard(title: "Logged sets", icon: "list.number", tint: AppTheme.cyan) {
                    if groupedLogs.isEmpty {
                        Text("No set logs stored for this completion.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    } else {
                        ForEach(groupedLogs, id: \.name) { group in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(group.name)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(AppTheme.textPrimary)
                                ForEach(group.logs) { log in
                                    setLogRow(log)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                ResultSectionCard(title: "XP breakdown", icon: "chart.bar.fill", tint: AppTheme.warning) {
                    historyRow("Base XP", "+\(completion.baseXPEarned)", tint: AppTheme.warning)
                    historyRow("Exercise XP", "+\(completion.exerciseXPEarned)", tint: AppTheme.warning)
                    historyRow("Progression XP", "+\(completion.progressionBonusXPEarned)", tint: AppTheme.warning)
                    historyRow("Completion", completion.wasPerfectCompletion ? "Perfect" : "Partial", tint: completion.wasPerfectCompletion ? AppTheme.success : AppTheme.textSecondary)
                }
                if let notes = completion.notes, !notes.isEmpty {
                    ResultSectionCard(title: "Notes", icon: "note.text", tint: AppTheme.textSecondary) {
                        Text(notes)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .hunterScreenPadding()
        }
        .scrollIndicators(.hidden)
        .hunterDetailScreen(title: completion.trainingProtocol?.title ?? "Strength Training", subtitle: completion.completedAt.formatted(date: .abbreviated, time: .omitted))
        .sheet(isPresented: $showEditSheet) {
            StrengthTrainingCorrectionView(drafts: $editDrafts, onApply: applyCorrection)
        }
    }

    private var metricsLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.Spacing.s))
            : AnyLayout(HStackLayout(alignment: .top, spacing: AppTheme.Spacing.m))
    }

    private var volumeText: String {
        let volume = HunterInsights.totalVolume(setLogs: setLogs)
        guard volume > 0 else { return "—" }
        return WeightDisplay.volume(volume)
    }

    private func setLogRow(_ log: ExerciseSetLog) -> some View {
        HStack(spacing: 10) {
            Text(log.isExtraSet ? "+\(log.setNumber)" : "\(log.setNumber)")
                .font(.caption.weight(.heavy).monospacedDigit())
                .foregroundStyle(log.isExtraSet ? AppTheme.warning : AppTheme.cyan)
                .frame(width: 30, height: 26)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill((log.isExtraSet ? AppTheme.warning : AppTheme.cyan).opacity(0.14)))

            VStack(alignment: .leading, spacing: 1) {
                Text(setPrimaryText(log))
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                    .accessibilityIdentifier("historySet-\(log.id.uuidString)")
                Text(setSecondaryText(log))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textMuted)
            }

            Spacer()
            if log.causedWeightIncrease {
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(AppTheme.warning)
            }
            if log.xpEarned > 0 {
                RewardChip(kind: .xp, value: log.xpEarned)
            }
        }
        .padding(.vertical, 2)
    }

    private func setPrimaryText(_ log: ExerciseSetLog) -> String {
        let weight = log.actualWeightText.map { "\($0) kg" } ?? "Bodyweight"
        if let reps = log.actualReps {
            return "\(weight) • \(reps) reps"
        }
        if let duration = log.actualDurationSeconds {
            return "\(weight) • \(duration)s"
        }
        return weight
    }

    private func setSecondaryText(_ log: ExerciseSetLog) -> String {
        var parts = [log.isExtraSet ? "Extra set" : "Planned set"]
        if log.causedWeightIncrease {
            parts.append("weight increase")
        }
        if log.pointsEarned > 0 {
            parts.append(String(format: "%.1f pts", log.pointsEarned))
        }
        return parts.joined(separator: " • ")
    }

    private func historyRow(_ title: String, _ value: String, tint: Color) -> some View {
        DetailRow(title: title, value: value, tint: tint)
    }

    private var editableLogs: [ExerciseSetLog] {
        setLogs.filter(\.wasCompleted)
    }

    private func applyCorrection() -> String? {
        do {
            correctionMessage = try StrengthHistoryCorrectionService(
                completion: completion,
                modelContext: modelContext,
                editableLogs: editableLogs
            ).apply(editDrafts)
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}

private enum StrengthCorrectionField: Hashable {
    case weight(UUID)
    case reps(UUID)
    case duration(UUID)
}

private struct StrengthTrainingCorrectionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var drafts: [StrengthSetEditDraft]
    let onApply: @MainActor () -> String?
    @FocusState private var focusedField: StrengthCorrectionField?
    @State private var showDiscardConfirmation = false
    @State private var saveError: String?

    private var hasChanges: Bool {
        drafts.contains(where: \.hasChanges)
    }

    private var fieldLayout: AnyLayout {
        dynamicTypeSize > .large
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.Spacing.s))
            : AnyLayout(HStackLayout(alignment: .top, spacing: AppTheme.Spacing.s))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                    Text("Saving recalculates your rewards and progress. You can undo the correction in the History timeline.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    ForEach(groupedDraftIDs, id: \.name) { group in
                        VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
                            SectionHeader(title: group.name, tint: AppTheme.strength)

                            ForEach(group.ids, id: \.self) { draftID in
                                if let binding = binding(for: draftID) {
                                    editSet(binding)
                                }
                            }
                        }
                        .hunterPanel(tint: AppTheme.strength)
                    }
                }
                .hunterScreenPadding()
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PrimaryActionButton(title: "Save correction", systemImage: "checkmark", tint: AppTheme.strength) {
                    focusedField = nil
                    if let error = onApply() {
                        saveError = error
                    } else {
                        dismiss()
                    }
                }
                .disabled(!hasChanges || !drafts.allSatisfy(\.isValid))
                .hunterScreenPadding(vertical: AppTheme.Spacing.s)
                .background(.bar)
            }
            .hunterDetailScreen(title: "Edit logged sets")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        focusedField = nil
                        if hasChanges {
                            showDiscardConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                }
            }
            .alert("Discard changes?", isPresented: $showDiscardConfirmation) {
                Button("Keep Editing", role: .cancel) {}
                Button("Discard", role: .destructive) { dismiss() }
            }
            .alert("Correction could not be saved", isPresented: saveErrorPresented) {
                Button("Keep Editing", role: .cancel) { saveError = nil }
            } message: {
                Text(saveError ?? "Try saving again.")
            }
        }
        .interactiveDismissDisabled(hasChanges)
        .presentationBackground(AppTheme.abyss)
    }

    private var saveErrorPresented: Binding<Bool> {
        Binding(
            get: { saveError != nil },
            set: {
                if !$0 {
                    saveError = nil
                }
            }
        )
    }

    private func editSet(_ draft: Binding<StrengthSetEditDraft>) -> some View {
        let state = draft.wrappedValue
        let setTitle = state.log.isExtraSet ? "Extra set \(state.log.setNumber)" : "Set \(state.log.setNumber)"
        let context = "\(state.log.exerciseName), \(setTitle)"
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Text(setTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(state.log.isExtraSet ? AppTheme.warning : AppTheme.textPrimary)
            fieldLayout {
                correctionField("Weight (kg)", context: context, text: draft.weightText, keyboard: .decimalPad, field: .weight(state.id), error: state.weightError)
                correctionField("Reps", context: context, text: draft.repsText, keyboard: .numberPad, field: .reps(state.id), error: state.repsError)
                correctionField("Time (sec)", context: context, text: draft.durationText, keyboard: .numberPad, field: .duration(state.id), error: state.durationError)
            }
        }
    }

    private var groupedDraftIDs: [(name: String, ids: [UUID])] {
        Dictionary(grouping: drafts, by: { $0.log.exerciseName })
            .map { group in
                (
                    name: group.key,
                    ids: group.value
                        .sorted {
                            if $0.log.setNumber == $1.log.setNumber {
                                return !$0.log.isExtraSet && $1.log.isExtraSet
                            }
                            return $0.log.setNumber < $1.log.setNumber
                        }
                        .map(\.id)
                )
            }
            .sorted { $0.name < $1.name }
    }

    private func binding(for id: UUID) -> Binding<StrengthSetEditDraft>? {
        guard let index = drafts.firstIndex(where: { $0.id == id }) else { return nil }
        return $drafts[index]
    }

    private func correctionField(_ title: String, context: String, text: Binding<String>, keyboard: UIKeyboardType, field: StrengthCorrectionField, error: String?) -> some View {
        let isFocused = focusedField == field
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
                TextField("—", text: text)
                    .keyboardType(keyboard)
                    .focused($focusedField, equals: field)
                    .font(.body.monospacedDigit())
                    .textFieldStyle(.plain)
                    .foregroundStyle(AppTheme.textPrimary)
                    .accessibilityLabel("\(context), \(title)")
                    .accessibilityHint(error ?? "")
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .hunterPanel(tint: error == nil ? AppTheme.cyan : AppTheme.danger, emphasis: isFocused || error != nil ? .active : .inset, padding: AppTheme.Spacing.s)
            .contentShape(Rectangle())
            .onTapGesture { focusedField = field }

            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(AppTheme.danger)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
