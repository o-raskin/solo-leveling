import Accessibility
import SwiftData
import SwiftUI

private enum CardioInputField: Hashable {
    case duration
    case distance
    case ascent
    case heartRate
    case incline
    case calories
    case notes
}

struct CardioLogView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var sessions: [CardioSession]
    @Query private var progressRecords: [CardioProgress]
    @Query(sort: \TrainingProtocol.orderIndex) private var protocols: [TrainingProtocol]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var trainingCompletions: [TrainingCompletion]
    @Query private var dailyQuests: [DailyQuest]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var questCompletions: [DailyQuestCompletion]
    @State private var cardioType = "running"
    @State private var durationText = "30"
    @State private var distanceText = ""
    @State private var inclineText = ""
    @State private var heartRateText = ""
    @State private var ascentText = ""
    @State private var caloriesText = ""
    @State private var rpe = 7
    @State private var notes = ""
    @State private var cardioResult: CardioCompletionResult?
    @State private var showDiscardConfirmation = false
    @State private var showOptionalMetrics = false
    @State private var attemptedSave = false
    @FocusState private var focusedInput: CardioInputField?
    private let types = CardioActivityDefinition.standard

    var body: some View {
        NavigationStack {
            form
                .hunterDetailScreen(title: "Log Cardio")
                .sheet(item: $cardioResult) { report in
                    CardioCompletionReportView(result: report) {
                        dismiss()
                    }
                    .presentationDetents([.large])
                    .presentationDragIndicator(.hidden)
                    .interactiveDismissDisabled()
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            HapticFeedback.lightImpact()
                            focusedInput = nil
                            requestDismissal()
                        }
                    }
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") { focusedInput = nil }
                    }
                }
                .alert("Discard cardio entry?", isPresented: $showDiscardConfirmation) {
                    Button("Keep Editing", role: .cancel) {}
                    Button("Discard", role: .destructive) { dismiss() }
                } message: {
                    Text("Your unsaved cardio metrics will be lost.")
                }
                .onChange(of: cardioType) { _, _ in
                    focusedInput = nil
                    HapticFeedback.selection()
                }
        }
        .interactiveDismissDisabled(hasUnsavedCardioInput && cardioResult == nil)
        .presentationBackground(AppTheme.abyss)
    }

    private var form: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                    activitySection
                    durationSection
                    if selectedActivity.requiresDistance {
                        metricField(title: "Distance (required)", unit: "km", text: $distanceText, keyboard: .decimalPad, field: .distance)
                    }
                    if selectedActivity.supportsAscent {
                        metricField(title: "Total ascent (optional)", unit: "m", text: $ascentText, keyboard: .decimalPad, field: .ascent)
                    }
                    if calculatedSpeed != nil {
                        calculatedMetrics
                    }
                    weeklyTarget
                    effortSection
                    metricsSection
                }
                .hunterScreenPadding()
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                saveBar {
                    focusedInput = nil
                    if let error = validationError {
                        attemptedSave = true
                        showOptionalMetrics = showOptionalMetrics || isOptional(error.field)
                        AccessibilityNotification.Announcement(error.message).post()
                        Task { @MainActor in
                            await Task.yield()
                            proxy.scrollTo(error.field, anchor: .center)
                        }
                    } else {
                        save()
                    }
                }
            }
        }
    }

    // MARK: Sections

    private func saveBar(action: @escaping () -> Void) -> some View {
        PrimaryActionButton(title: "Save Cardio", systemImage: "checkmark", tint: AppTheme.cardio, action: action)
            .disabled(profiles.isEmpty || cardioResult != nil)
            .accessibilityIdentifier("saveCardioButton")
            .hunterScreenPadding(vertical: AppTheme.Spacing.s)
            .background(.bar)
    }

    private var weeklyTarget: some View {
        let qualifying = ProgressionService.weeklyQualifyingCardioCount(from: sessions)
        let qualifies = ProgressionService.qualifiesForWeeklyCardio(durationMinutes: durationMinutes)
        let completed = min(weeklyQualifiedCount, 2)
        let targetMet = completed == 2
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Label("Weekly cardio · \(completed) of 2", systemImage: targetMet ? "checkmark.seal.fill" : "calendar")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(targetMet ? AppTheme.success : AppTheme.cardio)
            Text(weeklyTargetMessage(qualifies: qualifies, qualifying: qualifying))
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: AppTheme.cardio, emphasis: .inset, padding: AppTheme.Spacing.m)
        .accessibilityElement(children: .combine)
    }

    private var activitySection: some View {
        Menu {
            Picker("Activity", selection: $cardioType) {
                ForEach(types) { type in
                    Label(type.title, systemImage: type.icon)
                        .tag(type.id)
                }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: AppTheme.Spacing.m) {
                IconBadge(systemImage: selectedActivity.icon, tint: AppTheme.cardio)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Activity")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(selectedActivity.title)
                        .font(.hudTitle)
                        .foregroundStyle(AppTheme.textPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.cardio)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .hunterPanel(tint: AppTheme.cardio, padding: AppTheme.Spacing.m)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Cardio activity")
        .accessibilityValue(selectedActivity.title)
        .accessibilityIdentifier("cardioActivityPicker")
    }

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
            metricField(title: "Duration", unit: "min", text: $durationText, keyboard: .numberPad, field: .duration)
            LazyVGrid(columns: durationPresetColumns, spacing: AppTheme.Spacing.xs) {
                ForEach([20, 30, 45, 60], id: \.self) { minutes in
                    let isSelected = durationMinutes == minutes
                    Button {
                        HapticFeedback.selection()
                        durationText = String(minutes)
                        focusedInput = nil
                    } label: {
                        Text("\(minutes) min")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(isSelected ? AppTheme.void : AppTheme.cardio)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Capsule().fill(AppTheme.cardio.opacity(isSelected ? 1 : 0.12)))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(HunterPressStyle(scale: 0.94))
                    .accessibilityLabel("\(minutes) minutes")
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }

    private var effortSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
            SectionHeader(title: "Perceived effort", tint: effortTint(for: rpe)) {
                Text("\(rpe) / 10 · \(effortLabel)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(effortTint(for: rpe))
                    .accessibilityHidden(true)
            }
            Slider(value: Binding(get: { Double(rpe) }, set: { rpe = Int($0) }), in: 1 ... 10, step: 1) {
                Text("Perceived effort")
            } minimumValueLabel: {
                Text("Easy")
            } maximumValueLabel: {
                Text("Max")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(AppTheme.textSecondary)
            .tint(effortTint(for: rpe))
            .frame(minHeight: 44)
            .accessibilityValue("\(rpe) of 10, \(effortLabel)")
        }
        .hunterPanel(tint: effortTint(for: rpe))
    }

    private var metricsSection: some View {
        DisclosureGroup(isExpanded: $showOptionalMetrics) {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
                LazyVGrid(columns: formColumns, spacing: AppTheme.Spacing.s) {
                    if !selectedActivity.requiresDistance {
                        metricField(title: "Distance", unit: "km", text: $distanceText, keyboard: .decimalPad, field: .distance)
                    }
                    if selectedActivity.supportsHeartRate {
                        metricField(title: "Average heart rate", unit: "bpm", text: $heartRateText, keyboard: .numberPad, field: .heartRate)
                    }
                    if selectedActivity.supportsIncline {
                        metricField(title: "Average incline", unit: "%", text: $inclineText, keyboard: .decimalPad, field: .incline)
                    }
                    metricField(title: "Calories", unit: "kcal", text: $caloriesText, keyboard: .decimalPad, field: .calories)
                }
                TextField("Notes", text: $notes, axis: .vertical)
                    .focused($focusedInput, equals: .notes)
                    .textFieldStyle(.plain)
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1 ... 3)
                    .padding(AppTheme.Spacing.s)
                    .frame(minHeight: 44)
                    .hunterPanel(tint: AppTheme.cardio, emphasis: focusedInput == .notes ? .active : .inset, padding: 0)
            }
            .padding(.top, AppTheme.Spacing.s)
        } label: {
            Text("Optional metrics and notes")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
                .frame(minHeight: 44, alignment: .leading)
        }
        .tint(AppTheme.cardio)
        .hunterPanel(tint: AppTheme.cardio, padding: AppTheme.Spacing.s)
    }

    private var calculatedMetrics: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            if let speed = calculatedSpeed {
                DetailRow(title: "Average speed", value: String(format: "%.2f km/h", speed), tint: AppTheme.cardio, systemImage: "speedometer")
            }
            if let pace = calculatedPace, selectedActivity.id != "cycling" {
                DetailRow(title: "Pace", value: "\(pace / 60):\(String(format: "%02d", pace % 60)) / km", tint: AppTheme.warning, systemImage: "stopwatch.fill")
            }
            if selectedActivity.supportsAscent, let effortDistance = hikingEffortDistance {
                DetailRow(title: "Effort distance", value: String(format: "%.2f km", effortDistance), tint: AppTheme.purple, systemImage: "mountain.2.fill")
            }
        }
        .hunterPanel(tint: AppTheme.cardio, emphasis: .inset, padding: AppTheme.Spacing.m)
    }

    // MARK: Helpers

    private var formColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: AppTheme.Spacing.s), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
    }

    private var durationPresetColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: AppTheme.Spacing.s), count: dynamicTypeSize > .large ? 2 : 4)
    }

    private func metricField(title: String, unit: String, text: Binding<String>, keyboard: UIKeyboardType, field: CardioInputField) -> some View {
        let isFocused = focusedInput == field
        let validation = attemptedSave ? validationError : nil
        let error = validation?.field == field ? validation?.message : nil
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isFocused ? AppTheme.cardio : AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
                HStack(alignment: .firstTextBaseline, spacing: AppTheme.Spacing.xs) {
                    TextField(unit, text: text)
                        .keyboardType(keyboard)
                        .focused($focusedInput, equals: field)
                        .textFieldStyle(.plain)
                        .font(.metric(.title3))
                        .foregroundStyle(AppTheme.textPrimary)
                        .accessibilityLabel("\(title), \(unit)")
                        .accessibilityHint(error ?? "")
                        .accessibilityIdentifier("cardioInput-\(field)")
                    if !text.wrappedValue.isEmpty {
                        Text(unit)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .accessibilityHidden(true)
                    }
                }
            }
            .frame(minHeight: 44)
            .padding(AppTheme.Spacing.s)
            .hunterPanel(tint: error == nil ? AppTheme.cardio : AppTheme.danger, emphasis: isFocused || error != nil ? .active : .inset, padding: 0)
            .contentShape(Rectangle())
            .onTapGesture { focusedInput = field }
            if let error {
                Label(error, systemImage: "exclamationmark.circle.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.danger)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .id(field)
    }

    private var effortLabel: String {
        switch rpe {
        case ...3: "Easy"
        case 4 ... 6: "Moderate"
        case 7 ... 8: "Hard"
        case 9: "Very hard"
        default: "Max"
        }
    }

    private func effortTint(for value: Int) -> Color {
        switch value {
        case ...3: AppTheme.success
        case 4 ... 6: AppTheme.cyan
        case 7 ... 8: AppTheme.warning
        default: AppTheme.danger
        }
    }

    private func weeklyTargetMessage(qualifies: Bool, qualifying: Int) -> String {
        guard validDuration else { return "Sessions of at least 20 minutes count toward the weekly target." }
        guard qualifies else { return "Sessions under 20 minutes earn reduced XP and leave the target unchanged." }
        switch qualifying {
        case 0: return "This session will count toward your weekly target."
        case 1: return "This session will complete the target and earn 1 token."
        case 2: return "This session earns a third-session XP bonus."
        default: return "This session builds activity mastery."
        }
    }

    private var hasUnsavedCardioInput: Bool {
        cardioType != "running" ||
            durationText != "30" ||
            !distanceText.isEmpty ||
            !inclineText.isEmpty ||
            !heartRateText.isEmpty ||
            !ascentText.isEmpty ||
            !caloriesText.isEmpty ||
            rpe != 7 ||
            !notes.isEmpty
    }

    private func requestDismissal() {
        if hasUnsavedCardioInput {
            showDiscardConfirmation = true
        } else {
            dismiss()
        }
    }

    private var selectedActivity: CardioActivityDefinition {
        CardioActivityDefinition.definition(for: cardioType)
    }

    private var durationMinutes: Int {
        Int(durationText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }

    private var validDuration: Bool {
        (1 ... 1439).contains(durationMinutes)
    }

    private var weeklyQualifiedCount: Int {
        ProgressionService.weeklyCardioSessions(from: sessions).filter(\.countedTowardMandatoryWeeklyTarget).count
    }

    private var distance: Double? {
        decimalValue(distanceText)
    }

    private var incline: Double? {
        decimalValue(inclineText)
    }

    private var ascent: Double? {
        decimalValue(ascentText)
    }

    private var calories: Double? {
        decimalValue(caloriesText)
    }

    private var averageHeartRate: Int? {
        Int(heartRateText.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private var calculatedSpeed: Double? {
        guard validDuration, let distance, (0 ... 1000).contains(distance) else { return nil }
        return ProgressionService.cardioSpeed(distanceKm: distance, durationMinutes: durationMinutes)
    }

    private var calculatedPace: Int? {
        guard validDuration, let distance, (0 ... 1000).contains(distance) else { return nil }
        return ProgressionService.cardioPaceSecondsPerKm(distanceKm: distance, durationMinutes: durationMinutes)
    }

    private var hikingEffortDistance: Double? {
        guard let distance, validNumber(ascentText, parsed: ascent, in: 0 ... 10000) else { return nil }
        return distance + (ascent ?? 0) / 100
    }

    private var validationError: (field: CardioInputField, message: String)? {
        guard validDuration else { return (.duration, "Enter 1 to 1,439 whole minutes.") }
        guard validNumber(distanceText, parsed: distance, in: 0 ... 1000) else {
            return (.distance, "Enter a distance from 0 to 1,000 km.")
        }
        if selectedActivity.requiresDistance, (distance ?? 0) <= 0 {
            return (.distance, "Enter the distance you covered.")
        }
        if selectedActivity.supportsHeartRate,
           !heartRateText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !(30 ... 240).contains(averageHeartRate ?? 0)
        {
            return (.heartRate, "Enter a whole heart rate from 30 to 240 bpm.")
        }
        if selectedActivity.supportsAscent, !validNumber(ascentText, parsed: ascent, in: 0 ... 10000) {
            return (.ascent, "Enter total ascent from 0 to 10,000 m.")
        }
        if selectedActivity.supportsIncline, !validNumber(inclineText, parsed: incline, in: 0 ... 100) {
            return (.incline, "Enter an incline from 0 to 100%.")
        }
        if !validNumber(caloriesText, parsed: calories, in: 0 ... 20000) {
            return (.calories, "Enter calories from 0 to 20,000 kcal.")
        }
        return nil
    }

    private func isOptional(_ field: CardioInputField) -> Bool {
        switch field {
        case .duration, .ascent: false
        case .distance: !selectedActivity.requiresDistance
        default: true
        }
    }

    private func validNumber(_ text: String, parsed: Double?, in limits: ClosedRange<Double>) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || parsed.map(limits.contains) == true
    }

    private func decimalValue(_ text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "."))
    }

    private func save() {
        guard cardioResult == nil, validationError == nil, let profile = profiles.first else { return }
        focusedInput = nil
        let weeklyCount = ProgressionService.weeklyQualifyingCardioCount(from: sessions)
        let progress = progressRecord(for: cardioType)
        let input = CardioScoringInput(
            cardioType: cardioType,
            durationMinutes: durationMinutes,
            distanceKm: distance,
            averageSpeedKmh: calculatedSpeed,
            paceSecondsPerKm: calculatedPace,
            incline: selectedActivity.supportsIncline ? incline : nil,
            calories: calories,
            averageHeartRateBPM: selectedActivity.supportsHeartRate ? averageHeartRate : nil,
            totalAscentMeters: selectedActivity.supportsAscent ? ascent : nil,
            perceivedEffortRPE: rpe
        )
        let result = ProgressionService.evaluateCardioSession(
            progress: progress,
            previousWeeklySessions: weeklyCount,
            input: input
        )
        let totalXP = result.sessionXP + result.progressionBonusXP
        ProgressionService.addXP(to: profile, xp: totalXP, tokens: result.tokenReward)
        let session = CardioSession(
            cardioType: cardioType,
            durationMinutes: durationMinutes,
            distanceKm: distance,
            averageSpeedKmh: calculatedSpeed,
            averagePaceSecondsPerKm: calculatedPace,
            incline: selectedActivity.supportsIncline ? incline : nil,
            calories: calories,
            averageHeartRateBPM: selectedActivity.supportsHeartRate ? averageHeartRate : nil,
            totalAscentMeters: selectedActivity.supportsAscent ? ascent : nil,
            perceivedEffortRPE: rpe,
            notes: notes.isEmpty ? nil : notes,
            xpEarned: result.sessionXP,
            progressionBonusXPEarned: result.progressionBonusXP,
            masteryXPEarned: result.masteryXP,
            scoringVersion: ProgressionService.currentCardioScoringVersion,
            countedTowardMandatoryWeeklyTarget: result.countedTowardMandatoryWeeklyTarget
        )
        modelContext.insert(session)
        modelContext.insert(ActivityLog(type: "cardioCompleted", title: "Cardio logged", details: result.messages.joined(separator: ", "), sourceType: "cardio", sourceID: session.id.uuidString, xpDelta: totalXP, tokenDelta: result.tokenReward))
        let questBonus = completeScheduledTrainingQuestIfReady(cardioSessions: sessions + [session])
        let resultMessages = result.messages + (questBonus.map { ["[Quest] \($0.title): +\($0.xp) XP" + ($0.token > 0 ? ", +\($0.token) token" : "")] } ?? [])
        HapticFeedback.success()
        cardioResult = CardioCompletionResult(
            cardioType: cardioType,
            durationMinutes: durationMinutes,
            distanceKm: distance,
            averageSpeedKmh: calculatedSpeed,
            paceSecondsPerKm: calculatedPace,
            averageHeartRateBPM: session.averageHeartRateBPM,
            totalAscentMeters: session.totalAscentMeters,
            calories: session.calories,
            incline: session.incline,
            perceivedEffort: rpe,
            sessionXP: result.sessionXP,
            progressionBonusXP: result.progressionBonusXP,
            masteryXP: result.masteryXP,
            masteryProgressionXP: result.masteryProgressionXP,
            tokenReward: result.tokenReward,
            questBonusXP: questBonus?.xp ?? 0,
            questTokenReward: questBonus?.token ?? 0,
            countedTowardWeeklyTarget: result.countedTowardMandatoryWeeklyTarget,
            weeklyCountAfter: min(weeklyCount + (result.countedTowardMandatoryWeeklyTarget ? 1 : 0), 2),
            messages: resultMessages
        )
    }

    private func progressRecord(for type: String) -> CardioProgress {
        if let existing = progressRecords.first(where: { normalizedCardioType($0.cardioType) == normalizedCardioType(type) }) {
            return existing
        }

        let progress = CardioProgress(cardioType: type)
        modelContext.insert(progress)
        return progress
    }

    private func normalizedCardioType(_ type: String) -> String {
        type.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func completeScheduledTrainingQuestIfReady(cardioSessions updatedCardioSessions: [CardioSession]) -> QuestCompletionResult? {
        guard let profile = profiles.first else { return nil }
        let quest = dailyQuests.first { $0.title == ProgressionService.scheduledMandatoryTrainingQuestTitle }
        guard ProgressionService.shouldCompleteScheduledTrainingQuest(
            protocols: protocols,
            trainingCompletions: trainingCompletions,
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
}
