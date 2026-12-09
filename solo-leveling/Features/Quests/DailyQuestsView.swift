import SwiftData
import SwiftUI

struct DailyQuestsView: View {
    private enum Period: String, CaseIterable {
        case today = "Daily"
        case week = "Weekly"

        func includes(_ quest: DailyQuest) -> Bool {
            (quest.cadence == QuestCadence.weekly.rawValue) == (self == .week)
        }

        var resetLabel: String {
            self == .today ? "Resets at midnight" : "Resets on Monday"
        }
    }

    private struct QuestGroup: Identifiable {
        let category: String
        let quests: [DailyQuest]

        var id: String {
            category
        }
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query private var profiles: [UserProfile]
    @Query private var quests: [DailyQuest]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var completions: [DailyQuestCompletion]
    @State private var selectedQuest: DailyQuest?
    @State private var date = Date.now
    @State private var showCompleted = false

    private let router = AppRouter.shared
    private let periodPickerScrollID = "questPeriodPicker"
    private var period: Period {
        router.questBoardShowsWeekly ? .week : .today
    }

    private var periodSelection: Binding<Period> {
        Binding(get: { period }, set: { router.questBoardShowsWeekly = $0 == .week })
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroll in
                ScrollView {
                    let visibleQuests = quests.filter { $0.isActive && period.includes($0) }
                    let completedIDs = Set(visibleQuests.filter(isCompleted).map(\.id))

                    VStack(alignment: .leading, spacing: AppTheme.Spacing.xl) {
                        Group {
                            if dynamicTypeSize.isAccessibilitySize {
                                periodPicker.pickerStyle(.menu)
                            } else {
                                periodPicker.pickerStyle(.segmented)
                            }
                        }
                        .id(periodPickerScrollID)

                        if visibleQuests.isEmpty {
                            HunterEmptyState(
                                systemImage: "checklist",
                                title: "No quests",
                                message: period == .today ? "There are no quests for today." : "There are no quests for this week."
                            )
                        } else {
                            progressHeader(completed: completedIDs.count, total: visibleQuests.count)

                            ForEach(groups(for: visibleQuests.filter { !completedIDs.contains($0.id) })) { group in
                                questGroup(group)
                            }

                            if !completedIDs.isEmpty {
                                let completedQuests = visibleQuests
                                    .filter { completedIDs.contains($0.id) }
                                    .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
                                completedSection(completedQuests)
                            }
                        }
                    }
                    .hunterScreenPadding()
                }
                .onChange(of: period) { _, _ in
                    showCompleted = false
                    scroll.scrollTo(periodPickerScrollID, anchor: .top)
                }
            }
            .hunterRootScreen(title: "Quest Board")
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                date = .now
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    date = .now
                }
            }
            .sheet(item: $selectedQuest) { quest in
                QuestDetailsView(
                    quest: quest,
                    category: categoryTitle(ProgressionService.canonicalQuestCategory(quest.category)),
                    isCompleted: isCompleted(quest)
                ) {
                    if complete(quest) {
                        selectedQuest = nil
                    }
                }
            }
        }
    }

    private var periodPicker: some View {
        Picker("Quest period", selection: periodSelection) {
            ForEach(Period.allCases, id: \.self) { period in
                Text(period.rawValue).tag(period)
            }
        }
    }

    private func progressHeader(completed: Int, total: Int) -> some View {
        let isComplete = completed == total
        let tint = isComplete ? AppTheme.success : AppTheme.quest
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
            HStack(spacing: AppTheme.Spacing.s) {
                if isComplete {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(tint)
                        .accessibilityHidden(true)
                }
                Text("\(completed) of \(total) quests complete")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
            }
            HunterProgressBar(progress: Double(completed) / Double(total), tint: tint, height: 5)
                .accessibilityHidden(true)
            Text(period.resetLabel)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .hunterPanel(tint: tint)
        .accessibilityElement(children: .combine)
    }

    private func groups(for quests: [DailyQuest]) -> [QuestGroup] {
        let categoryOrder = period == .week ? ["training", "recovery", "nutrition", "bodyweight"] : ["nutrition", "bodyweight", "recovery", "training"]
        return Dictionary(grouping: quests) { ProgressionService.canonicalQuestCategory($0.category) }
            .map { category, quests in
                QuestGroup(
                    category: category,
                    quests: quests.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
                )
            }
            .sorted {
                let leftIndex = categoryOrder.firstIndex(of: $0.category) ?? categoryOrder.count
                let rightIndex = categoryOrder.firstIndex(of: $1.category) ?? categoryOrder.count
                return leftIndex == rightIndex
                    ? $0.category.localizedCaseInsensitiveCompare($1.category) == .orderedAscending
                    : leftIndex < rightIndex
            }
    }

    private func questGroup(_ group: QuestGroup) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            SectionHeader(title: categoryTitle(group.category), tint: AppTheme.quest)
            questRows(group.quests, isCompleted: false)
                .hunterPanel(padding: AppTheme.Spacing.m)
        }
    }

    private func completedSection(_ quests: [DailyQuest]) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Button {
                showCompleted.toggle()
            } label: {
                HStack {
                    Label("Completed quests (\(quests.count))", systemImage: "checkmark.circle")
                        .font(.headline)
                    Spacer(minLength: AppTheme.Spacing.s)
                    Image(systemName: showCompleted ? "chevron.down" : "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .foregroundStyle(AppTheme.success)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(showCompleted ? "Expanded" : "Collapsed")
            .accessibilityIdentifier("questCompletedDisclosure")

            if showCompleted {
                questRows(quests, isCompleted: true)
            }
        }
        .hunterPanel(padding: AppTheme.Spacing.m)
    }

    private func questRows(_ quests: [DailyQuest], isCompleted: Bool) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(quests.enumerated()), id: \.element.id) { index, quest in
                QuestRow(
                    quest: quest,
                    isCompleted: isCompleted,
                    onDetails: { selectedQuest = quest },
                    onComplete: { _ = complete(quest) }
                )
                if index < quests.count - 1 {
                    Divider()
                }
            }
        }
    }

    private func categoryTitle(_ category: String) -> String {
        category.replacingOccurrences(of: "_", with: " ").capitalized
    }

    private func isCompleted(_ quest: DailyQuest) -> Bool {
        DailyQuestService.isCompletedForCadence(quest, completions: completions, now: date)
    }

    private func complete(_ quest: DailyQuest) -> Bool {
        guard let profile = profiles.first,
              let result = DailyQuestService.complete(quest, profile: profile, completions: completions, modelContext: modelContext)
        else { return false }

        date = .now
        HapticFeedback.success()
        SystemToastCenter.shared.show(
            SystemToast(title: "Quest complete", message: result.title, icon: "checkmark.seal.fill", tint: AppTheme.cyan, xp: result.xp, tokens: result.token)
        )
        return true
    }
}

private struct QuestRow: View {
    let quest: DailyQuest
    let isCompleted: Bool
    let onDetails: () -> Void
    let onComplete: () -> Void

    private var isAutomatic: Bool {
        DailyQuestService.isAutomatic(quest)
    }

    private var status: String {
        quest.cadence == QuestCadence.weekly.rawValue ? "Completed this week" : "Completed today"
    }

    private var metadata: String {
        let rewards = quest.tokenReward > 0
            ? ["+\(quest.xpReward.formatted()) XP", quest.tokenReward == 1 ? "+1 token" : "+\(quest.tokenReward.formatted()) tokens"]
            : ["+\(quest.xpReward.formatted()) XP"]
        let target = isAutomatic ? "Tracked automatically" : questTarget(quest)
        return ([target].compactMap { $0 } + rewards).joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: AppTheme.Spacing.s) {
            VStack(alignment: .leading, spacing: 0) {
                Button(action: onDetails) {
                    HStack(spacing: AppTheme.Spacing.s) {
                        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                            Text(quest.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.textPrimary)

                            if !isCompleted {
                                Text(metadata)
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textMuted)
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("questDetails-\(quest.title)")
                .accessibilityHint("Shows quest details")

                if isCompleted {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(AppTheme.success)
                        .padding(.bottom, AppTheme.Spacing.xs)
                        .accessibilityIdentifier("questCompletionStatus-\(quest.title)")
                }
            }

            if isCompleted {
                statusIcon("checkmark.circle.fill", tint: AppTheme.success)
            } else if isAutomatic {
                statusIcon("gearshape", tint: AppTheme.quest)
            } else {
                CircleIconButton(
                    systemImage: "checkmark",
                    tint: AppTheme.quest,
                    size: 34,
                    accessibilityLabel: "Complete \(quest.title)",
                    action: onComplete
                )
                .accessibilityIdentifier("questComplete-\(quest.title)")
            }
        }
        .padding(.vertical, AppTheme.Spacing.xs)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("questRow-\(quest.title)")
    }

    private func statusIcon(_ symbol: String, tint: Color) -> some View {
        Image(systemName: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .frame(width: 44, height: 44)
            .accessibilityHidden(true)
    }
}

private struct QuestDetailsView: View {
    @Environment(\.dismiss) private var dismiss

    let quest: DailyQuest
    let category: String
    let isCompleted: Bool
    let onComplete: () -> Void

    private var isAutomatic: Bool {
        DailyQuestService.isAutomatic(quest)
    }

    private var isWeekly: Bool {
        quest.cadence == QuestCadence.weekly.rawValue
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
                        Text(category)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.cyan)
                        Text(quest.title)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        Text(quest.questDescription)
                            .font(.body)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
                        DetailRow(title: "Frequency", value: isWeekly ? "Weekly" : "Daily")
                        if let target = questTarget(quest) {
                            DetailRow(title: "Target", value: target)
                        }
                        DetailRow(title: "XP", value: quest.xpReward.formatted())
                        if quest.tokenReward > 0 {
                            DetailRow(title: "Tokens", value: quest.tokenReward.formatted())
                        }
                    }
                    .hunterPanel()

                    if isCompleted {
                        Label(isWeekly ? "Completed this week" : "Completed today", systemImage: "checkmark.circle")
                            .foregroundStyle(AppTheme.success)
                    } else if isAutomatic {
                        Text("Completes automatically when you finish your scheduled strength and cardio sessions.")
                            .foregroundStyle(AppTheme.textSecondary)
                    } else {
                        PrimaryActionButton(title: "Complete quest", systemImage: "checkmark", action: onComplete)
                    }
                }
                .hunterScreenPadding()
            }
            .hunterDetailScreen(title: "Quest details")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private func questTarget(_ quest: DailyQuest) -> String? {
    guard let value = quest.targetValue, value.isFinite else { return nil }
    return [value.formatted(.number.precision(.fractionLength(0 ... 1))), quest.targetUnit]
        .compactMap { $0 }
        .joined(separator: " ")
        .trimmingCharacters(in: .whitespaces)
}
