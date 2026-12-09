import SwiftData
import SwiftUI

private enum TrainingHistoryEntry: Identifiable {
    case strength(TrainingCompletion)
    case cardio(CardioSession)
    case system(ActivityLog)

    var id: String {
        switch self {
        case let .strength(completion): "strength-\(completion.id.uuidString)"
        case let .cardio(session): "cardio-\(session.id.uuidString)"
        case let .system(log): "system-\(log.id.uuidString)"
        }
    }

    var date: Date {
        switch self {
        case let .strength(completion): completion.completedAt
        case let .cardio(session): session.completedAt
        case let .system(log): log.date
        }
    }

    var route: TrainingHistoryRoute {
        switch self {
        case let .strength(completion): .strength(completion.id)
        case let .cardio(session): .cardio(session.id)
        case let .system(log): .system(log.id)
        }
    }
}

private enum TrainingHistoryRoute: Hashable {
    case strength(UUID)
    case cardio(UUID)
    case system(UUID)
}

private struct HistorySwipeActionRow<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let id: String
    let canReveal: Bool
    let onRevert: () -> Void
    @ViewBuilder let content: Content
    @Binding var activeRevealID: String?
    @State private var dragOffset: CGFloat = 0

    private let actionWidth: CGFloat = 78
    private let revealDistance: CGFloat = 86
    private let revealThreshold: CGFloat = 42
    private var isRevealed: Bool {
        activeRevealID == id
    }

    private var isActionVisible: Bool {
        isRevealed || dragOffset < -1
    }

    private var revealProgress: Double {
        guard revealDistance > 0 else { return 0 }
        return min(Double(abs(dragOffset) / revealDistance), 1)
    }

    init(id: String, canReveal: Bool, activeRevealID: Binding<String?>, onRevert: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.id = id
        self.canReveal = canReveal
        _activeRevealID = activeRevealID
        self.onRevert = onRevert
        self.content = content()
    }

    var body: some View {
        let row = ZStack(alignment: .trailing) {
            if canReveal, isActionVisible {
                rollbackActionButton
                    .frame(width: actionWidth)
                    .opacity(isRevealed ? 1 : max(0.35, revealProgress))
                    .scaleEffect(0.96 + (0.04 * revealProgress), anchor: .trailing)
                    .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .trailing)))
                    .accessibilityHidden(!isRevealed)
            }

            content
                .contentShape(Rectangle())
                .offset(x: canReveal ? dragOffset : 0)
                .overlay {
                    if isRevealed {
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture {
                                resetReveal()
                            }
                    }
                }
        }

        Group {
            if canReveal {
                row
                    .contentShape(Rectangle())
                    .simultaneousGesture(revealGesture)
                    .accessibilityAction(named: "Rollback") {
                        onRevert()
                    }
                    .contextMenu {
                        Button(role: .destructive, action: onRevert) {
                            Label("Rollback", systemImage: "arrow.uturn.backward")
                        }
                    }
            } else {
                row
            }
        }
        .clipped()
        .onChange(of: canReveal) { _, newValue in
            if !newValue {
                resetReveal()
            }
        }
        .onChange(of: activeRevealID) { _, newValue in
            guard newValue != id else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                dragOffset = 0
            }
        }
    }

    private var revealGesture: some Gesture {
        DragGesture(minimumDistance: 18)
            .onChanged { value in
                guard canReveal else { return }
                let horizontal = value.translation.width
                let vertical = abs(value.translation.height)
                guard abs(horizontal) > vertical, isRevealed || horizontal < 0 else { return }
                let baseOffset = isRevealed ? -revealDistance : 0
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    dragOffset = min(max(baseOffset + horizontal, -revealDistance), 0)
                }
            }
            .onEnded { value in
                guard canReveal else { return }
                let translation = value.translation
                let isHorizontal = abs(translation.width) > abs(translation.height)
                let projectedOffset = (isRevealed ? -revealDistance : 0) + value.predictedEndTranslation.width
                let shouldReveal = isHorizontal ? projectedOffset < -revealThreshold : isRevealed
                withAnimation(reduceMotion ? nil : .interactiveSpring(response: 0.24, dampingFraction: 0.86)) {
                    if shouldReveal {
                        activeRevealID = id
                    } else if isRevealed {
                        activeRevealID = nil
                    }
                    dragOffset = shouldReveal ? -revealDistance : 0
                }
            }
    }

    private func resetReveal() {
        withAnimation(reduceMotion ? nil : .interactiveSpring(response: 0.22, dampingFraction: 0.88)) {
            if activeRevealID == id {
                activeRevealID = nil
            }
            dragOffset = 0
        }
    }

    private var rollbackActionButton: some View {
        Button {
            resetReveal()
            onRevert()
        } label: {
            VStack(spacing: 5) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.headline.weight(.bold))
                Text("Rollback")
                    .font(.caption2.weight(.heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }
            .foregroundStyle(AppTheme.warning)
            .padding(.horizontal, 8)
            .padding(.vertical, 12)
            .frame(width: actionWidth)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.Radius.panel, style: .continuous)
                    .fill(AppTheme.warning.opacity(0.14))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Radius.panel, style: .continuous)
                    .strokeBorder(AppTheme.warning.opacity(0.45), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: AppTheme.Radius.panel, style: .continuous))
        }
        .buttonStyle(HunterPressStyle())
    }
}

private enum CalendarActivityMarker: String, CaseIterable, Identifiable {
    case strength = "Strength"
    case cardio = "Cardio"
    case quest = "Quest"
    case rest = "Rest"
    case penalty = "Penalty"

    var id: Self {
        self
    }

    var tint: Color {
        switch self {
        case .strength: AppTheme.strength
        case .cardio: AppTheme.cardio
        case .quest: AppTheme.quest
        case .rest: AppTheme.rest
        case .penalty: AppTheme.penalty
        }
    }

    func isPresent(in activity: DayActivity) -> Bool {
        switch self {
        case .strength: activity.strength > 0
        case .cardio: activity.cardio > 0
        case .quest: activity.quests > 0
        case .rest: activity.restDay
        case .penalty: activity.penalty
        }
    }
}

private enum HistoryPresentation: String, CaseIterable, Identifiable {
    case calendar = "Calendar"
    case timeline = "Timeline"

    var id: Self {
        self
    }
}

struct TrainingHistoryView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var trainingCompletions: [TrainingCompletion]
    @Query private var setLogs: [ExerciseSetLog]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var questCompletions: [DailyQuestCompletion]
    @Query(sort: \ActivityLog.date, order: .reverse) private var activityLogs: [ActivityLog]
    @Query(sort: \PenaltyReport.reportedDate, order: .reverse) private var penalties: [PenaltyReport]
    @Query(sort: \RewardRedemption.redeemedAt, order: .reverse) private var rewardRedemptions: [RewardRedemption]
    @State private var navigationPath: [TrainingHistoryRoute] = []
    @State private var selectedDate = Date()
    @State private var visibleMonth = Date()
    @State private var activeHistorySwipeID: String?
    @State private var pendingRollbackEntry: TrainingHistoryEntry?
    @State private var rollbackErrorMessage: String?
    @State private var presentation: HistoryPresentation = .calendar
    @State private var filter: HistoryFilter = .all
    private let router = AppRouter.shared
    private let calendar = ProgressionService.mondayFirstCalendar()

    private var entries: [TrainingHistoryEntry] {
        (
            trainingCompletions.map(TrainingHistoryEntry.strength) +
                cardioSessions.map(TrainingHistoryEntry.cardio) +
                activityLogs
                .filter { !["trainingCompleted", "cardioCompleted"].contains($0.type) }
                .map(TrainingHistoryEntry.system)
        )
        .sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollViewReader { scroll in
                historyList(scroll: scroll)
            }
        }
    }

    private let selectedDayID = "historySelectedDay"

    private var presentationPicker: some View {
        Picker("History view", selection: $presentation) {
            ForEach(HistoryPresentation.allCases) { option in
                Text(option.rawValue).tag(option)
            }
        }
        .accessibilityIdentifier("historyPresentationPicker")
    }

    private func historyList(scroll: ScrollViewProxy) -> some View {
        List {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    presentationPicker.pickerStyle(.menu)
                } else {
                    presentationPicker.pickerStyle(.segmented)
                }
            }
            .historyListRowStyle(top: 8, bottom: 8)

            switch presentation {
            case .calendar: calendarRows
            case .timeline: timelineRows
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .hunterRootScreen(title: "History Archive")
        .onChange(of: router.requestedHistoryDate, initial: true) { _, requestedDate in
            guard let requestedDate else { return }
            navigationPath = []
            presentation = .calendar
            selectedDate = requestedDate
            visibleMonth = requestedDate
            router.requestedHistoryDate = nil
            Task { @MainActor in
                await Task.yield()
                scroll.scrollTo(selectedDayID, anchor: .top)
            }
        }
        .onChange(of: presentation) { _, _ in activeHistorySwipeID = nil }
        .onChange(of: filter) { _, _ in activeHistorySwipeID = nil }
        .navigationDestination(for: TrainingHistoryRoute.self) { route in
            historyDestination(for: route)
        }
        .alert("Rollback history entry?", isPresented: rollbackConfirmationPresented) {
            Button("Cancel", role: .cancel) {
                pendingRollbackEntry = nil
            }
            Button("Rollback", role: .destructive) {
                if let pendingRollbackEntry {
                    HapticFeedback.strongImpact()
                    rollback(pendingRollbackEntry)
                }
                pendingRollbackEntry = nil
            }
        } message: {
            Text(pendingRollbackEntry.map(rollbackConfirmationMessage(for:)) ?? "This action will be written to the activity ledger.")
        }
        .alert("Rollback failed", isPresented: rollbackErrorPresented) {
            Button("OK", role: .cancel) {
                rollbackErrorMessage = nil
            }
        } message: {
            Text(rollbackErrorMessage ?? "The history entry was not changed.")
        }
    }

    @ViewBuilder
    private var calendarRows: some View {
        let activity = HunterInsights.activityByDay(
            trainingCompletions: trainingCompletions,
            cardioSessions: cardioSessions,
            questCompletions: questCompletions,
            activityLogs: activityLogs,
            penalties: penalties,
            calendar: calendar
        )
        calendarPanel(activity: activity)
            .historyListRowStyle()

        if calendar.isDate(selectedDate, equalTo: visibleMonth, toGranularity: .month) {
            selectedDaySummary(hasRestDay: activity[calendar.startOfDay(for: selectedDate)]?.restDay == true)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(selectedDayID)
                .id(selectedDayID)
                .historyListRowStyle()
        } else {
            Text("Select a day to see its activity.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .historyListRowStyle()
        }

        VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: "Month summary", tint: AppTheme.purple)
            monthOverview
        }
        .hunterPanel(tint: AppTheme.purple, padding: AppTheme.Spacing.m)
        .historyListRowStyle()
    }

    @ViewBuilder
    private var timelineRows: some View {
        let allEntries = entries
        let timeline = groupedEntries(from: allEntries.filter { filter.matches($0) })

        filterBar
            .historyListRowStyle(top: 10, bottom: 4)

        if timeline.isEmpty {
            HunterEmptyState(
                systemImage: "clock.arrow.circlepath",
                title: allEntries.isEmpty ? "No activity yet" : "No \(filter.title.lowercased()) entries",
                message: allEntries.isEmpty ? "Your workouts, quests and other activity will appear here." : "Choose a different activity type to see more entries.",
                tint: AppTheme.purple
            )
            .historyListRowStyle()
        } else {
            ForEach(timeline, id: \.day) { group in
                dayHeader(group.day, count: group.entries.count)
                    .historyListRowStyle(top: 16, bottom: 2)
                ForEach(group.entries) { entry in
                    HistorySwipeActionRow(id: entry.id, canReveal: canRollback(entry), activeRevealID: $activeHistorySwipeID) {
                        requestRollback(entry)
                    } content: {
                        Button {
                            openEntry(entry.route)
                        } label: {
                            historyListRow(for: entry)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("historyTimelineEntry-\(entry.id)")
                    }
                    .historyListRowStyle(top: 5, bottom: 5)
                }
            }
        }
    }

    /// Filtered entries grouped by calendar day (newest first, order preserved inside each day).
    private func groupedEntries(from entries: [TrainingHistoryEntry]) -> [(day: Date, entries: [TrainingHistoryEntry])] {
        let grouped = Dictionary(grouping: entries) { calendar.startOfDay(for: $0.date) }
        return grouped.keys.sorted(by: >).map { (day: $0, entries: grouped[$0] ?? []) }
    }

    private var monthOverview: some View {
        let interval = calendar.dateInterval(of: .month, for: visibleMonth)
        let isInMonth: (Date) -> Bool = { interval?.contains($0) ?? false }
        let strength = trainingCompletions.filter { !$0.isReverted && isInMonth($0.completedAt) }
        let cardio = cardioSessions.filter { !$0.isReverted && isInMonth($0.completedAt) }
        let quests = questCompletions.filter { !$0.isReverted && isInMonth($0.completedAt) }
        let xpEarned = strength.reduce(0) { $0 + $1.totalXPEarned }
            + cardio.reduce(0) { $0 + $1.xpEarned + $1.progressionBonusXPEarned }
            + quests.reduce(0) { $0 + $1.xpEarned }
        let activeDays = Set(
            strength.map { calendar.startOfDay(for: $0.completedAt) }
                + cardio.map { calendar.startOfDay(for: $0.completedAt) }
                + quests.map { calendar.startOfDay(for: $0.completedAt) }
        ).count

        let columns = Array(
            repeating: GridItem(.flexible(), spacing: AppTheme.Spacing.s),
            count: dynamicTypeSize.isAccessibilitySize ? 2 : 4
        )
        return LazyVGrid(columns: columns, alignment: .leading, spacing: AppTheme.Spacing.s) {
            InlineMetric(value: "\(strength.count)", label: "Strength", tint: AppTheme.strength)
            InlineMetric(value: "\(cardio.count)", label: "Cardio", tint: AppTheme.cardio)
            InlineMetric(value: "\(activeDays)", label: "Active days")
            InlineMetric(value: xpEarned.formatted(.number.notation(.compactName)), label: "XP earned", tint: AppTheme.purple)
        }
    }

    private var filterBar: some View {
        SectionHeader(title: "Activity type", tint: filter.tint) {
            Picker("Activity type", selection: $filter) {
                ForEach(HistoryFilter.allCases) { option in
                    Label(option.title, systemImage: option.icon)
                        .tag(option)
                }
            }
            .pickerStyle(.menu)
            .tint(filter.tint)
            .frame(minHeight: 44)
            .accessibilityIdentifier("historyFilterPicker")
        }
    }

    private func dayHeader(_ day: Date, count: Int) -> some View {
        HStack {
            Text(dayTitle(day).uppercased())
                .font(.hudCaption)
                .tracking(1.1)
                .foregroundStyle(calendar.isDateInToday(day) ? AppTheme.cyan : AppTheme.textSecondary)
            Rectangle()
                .fill(AppTheme.hairline)
                .frame(height: 1)
            Text("\(count)")
                .font(.caption2.weight(.heavy).monospacedDigit())
                .foregroundStyle(AppTheme.textMuted)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func dayTitle(_ day: Date) -> String {
        if calendar.isDateInToday(day) {
            return "Today"
        }
        if calendar.isDateInYesterday(day) {
            return "Yesterday"
        }
        return day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    private var rollbackConfirmationPresented: Binding<Bool> {
        Binding(
            get: { pendingRollbackEntry != nil },
            set: { isPresented in
                if !isPresented {
                    pendingRollbackEntry = nil
                }
            }
        )
    }

    private var rollbackErrorPresented: Binding<Bool> {
        Binding(
            get: { rollbackErrorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    rollbackErrorMessage = nil
                }
            }
        )
    }

    @ViewBuilder
    private func historyListRow(for entry: TrainingHistoryEntry) -> some View {
        switch entry {
        case let .strength(completion):
            historyCard(
                title: completion.trainingProtocol?.title ?? "Strength Training",
                subtitle: completion.completedAt.formatted(date: .omitted, time: .shortened),
                meta: completion.isReverted ? "Rolled back" : "+\(completion.totalXPEarned) XP · +\(completion.rewardTokensEarned) tokens",
                icon: "figure.strengthtraining.traditional",
                tint: completion.isReverted ? AppTheme.locked : AppTheme.strength,
                status: completion.isReverted ? "reverted" : completion.wasPerfectCompletion ? "perfect" : "completed"
            )
        case let .cardio(session):
            historyCard(
                title: "\(CardioActivityDefinition.definition(for: session.cardioType).title) Cardio",
                subtitle: session.completedAt.formatted(date: .omitted, time: .shortened),
                meta: session.isReverted ? "Rolled back" : "+\(session.xpEarned + session.progressionBonusXPEarned) XP · \(session.durationMinutes) min" + (session.distanceKm.map { String(format: " · %.1f km", $0) } ?? ""),
                icon: CardioActivityDefinition.definition(for: session.cardioType).icon,
                tint: session.isReverted ? AppTheme.locked : AppTheme.cardio,
                status: session.isReverted ? "reverted" : session.countedTowardMandatoryWeeklyTarget ? "counted" : "optional"
            )
        case let .system(log):
            historyCard(
                title: log.title,
                subtitle: log.date.formatted(date: .omitted, time: .shortened),
                meta: log.isReverted ? "Rolled back" : systemLogMeta(for: log),
                icon: systemLogIcon(for: log.type),
                tint: log.isReverted ? AppTheme.locked : systemLogTint(for: log),
                status: log.isReverted ? "reverted" : log.type
            )
        }
    }

    private func openEntry(_ route: TrainingHistoryRoute) {
        HapticFeedback.selection()
        activeHistorySwipeID = nil
        navigationPath.append(route)
    }

    @ViewBuilder
    private func historyDestination(for route: TrainingHistoryRoute) -> some View {
        switch route {
        case let .strength(id):
            if let completion = trainingCompletions.first(where: { $0.id == id }) {
                StrengthHistoryDetailView(completion: completion, setLogs: logs(for: completion))
            } else {
                missingHistoryEntryView
            }
        case let .cardio(id):
            if let session = cardioSessions.first(where: { $0.id == id }) {
                CardioHistoryDetailView(session: session)
            } else {
                missingHistoryEntryView
            }
        case let .system(id):
            if let log = activityLogs.first(where: { $0.id == id }) {
                SystemHistoryDetailView(log: log)
            } else {
                missingHistoryEntryView
            }
        }
    }

    private var missingHistoryEntryView: some View {
        HunterEmptyState(
            systemImage: "exclamationmark.triangle.fill",
            title: "History entry unavailable",
            message: "This record may have been reset or replaced by an import.",
            tint: AppTheme.warning
        )
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .shadowFitBackground()
    }

    private func calendarPanel(activity: [Date: DayActivity]) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: visibleMonth.formatted(.dateTime.month(.wide).year()), tint: AppTheme.purple) {
                calendarMonthControls
            }
            monthGrid(activity: activity)
            calendarLegend
        }
        .hunterPanel(tint: AppTheme.purple, padding: 12)
    }

    private var calendarMonthControls: some View {
        HStack(spacing: 0) {
            CircleIconButton(systemImage: "chevron.left", tint: AppTheme.purple, size: 34, accessibilityLabel: "Previous month") {
                shiftMonth(by: -1)
            }
            Button {
                let today = Date.now
                visibleMonth = today
                selectedDate = today
            } label: {
                Text("Today")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.cyan)
                    .padding(.horizontal, AppTheme.Spacing.s)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(HunterPressStyle())
            .accessibilityLabel("Jump to today")
            CircleIconButton(systemImage: "chevron.right", tint: AppTheme.purple, size: 34, accessibilityLabel: "Next month") {
                shiftMonth(by: 1)
            }
        }
    }

    private func shiftMonth(by offset: Int) {
        guard let monthStart = calendar.dateInterval(of: .month, for: visibleMonth)?.start,
              let month = calendar.date(byAdding: .month, value: offset, to: monthStart) else { return }
        visibleMonth = month
    }

    private func monthGrid(activity: [Date: DayActivity]) -> some View {
        let symbols = calendar.shortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        let today = calendar.startOfDay(for: .now)
        return Grid(horizontalSpacing: AppTheme.Spacing.xs, verticalSpacing: AppTheme.Spacing.xs) {
            GridRow {
                ForEach(symbols.indices, id: \.self) { offset in
                    Text(symbols[(first + offset) % symbols.count].prefix(2).uppercased())
                        .font(.hudCaption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }

            ForEach(Array(monthRows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, date in
                        if let date {
                            calendarDayButton(for: date, today: today, activity: activity[date])
                        } else {
                            Color.clear
                                .frame(height: 44)
                                .frame(maxWidth: .infinity)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
        }
    }

    private func calendarDayButton(for date: Date, today: Date, activity: DayActivity?) -> some View {
        let day = calendar.component(.day, from: date)
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = date == today
        let markers = CalendarActivityMarker.allCases.filter { marker in
            activity.map { marker.isPresent(in: $0) } ?? false
        }
        let shape = RoundedRectangle(cornerRadius: AppTheme.Radius.tile, style: .continuous)
        let foreground = isToday ? AppTheme.cyan : (date > today ? AppTheme.textMuted : AppTheme.textPrimary)
        let border = isSelected ? AppTheme.cyan : (isToday ? AppTheme.cyan.opacity(0.46) : .clear)

        return Button {
            HapticFeedback.selection()
            selectedDate = date
        } label: {
            VStack(spacing: AppTheme.Spacing.xs) {
                Text(day.formatted(.number.grouping(.never)))
                    .font(.metric(.subheadline, weight: isSelected || isToday ? .bold : .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(foreground)
                HStack(spacing: 2) {
                    ForEach(CalendarActivityMarker.allCases) { marker in
                        Circle()
                            .fill(markers.contains(marker) ? marker.tint : .clear)
                            .frame(width: 4, height: 4)
                    }
                }
                .accessibilityHidden(true)
            }
            .frame(height: 44)
            .frame(maxWidth: .infinity)
            .background {
                ZStack {
                    shape.fill(markers.isEmpty ? .clear : AppTheme.elevatedSurface)
                    if isSelected {
                        shape.fill(AppTheme.cyan.opacity(0.18))
                    }
                }
            }
            .overlay(shape.strokeBorder(border, lineWidth: isSelected ? 1.5 : 1).allowsHitTesting(false))
            .contentShape(shape)
        }
        .buttonStyle(HunterPressStyle(scale: 0.92))
        .accessibilityLabel(date.formatted(date: .complete, time: .omitted))
        .accessibilityValue(markers.isEmpty ? "No logs" : markers.map(\.rawValue).joined(separator: ", "))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("historyCalendarDay-\(day)")
    }

    private var calendarLegend: some View {
        let markers = CalendarActivityMarker.allCases
        return ViewThatFits(in: .horizontal) {
            legendRow(markers[...])
            VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                legendRow(markers.prefix(3))
                legendRow(markers.suffix(2))
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityHidden(true)
    }

    private func legendRow(_ markers: ArraySlice<CalendarActivityMarker>) -> some View {
        HStack(spacing: AppTheme.Spacing.m) {
            ForEach(markers) { marker in
                HStack(spacing: AppTheme.Spacing.xs) {
                    Circle().fill(marker.tint).frame(width: 5, height: 5)
                    Text(marker.rawValue)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(1)
                }
                .fixedSize()
            }
        }
    }

    private func selectedDaySummary(hasRestDay: Bool) -> some View {
        let strength = dayTrainingCompletions
        let cardio = dayCardioSessions
        let quests = dayQuestCompletions
        let penalties = dayPenalties

        return VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
            SectionHeader(title: selectedDate.formatted(.dateTime.weekday(.wide).day().month(.wide)), tint: AppTheme.cyan)
            if strength.isEmpty, cardio.isEmpty, quests.isEmpty, penalties.isEmpty, !hasRestDay {
                Text("No logs for this day.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                ForEach(strength) { completion in
                    calendarSummaryRow(icon: "figure.strengthtraining.traditional", title: completion.trainingProtocol?.title ?? "Strength training", detail: "+\(completion.totalXPEarned) XP · +\(completion.rewardTokensEarned) tokens", tint: AppTheme.strength, route: .strength(completion.id))
                }
                ForEach(cardio) { session in
                    let activity = CardioActivityDefinition.definition(for: session.cardioType)
                    calendarSummaryRow(icon: activity.icon, title: "\(activity.title) cardio", detail: "\(session.durationMinutes) min · +\(session.xpEarned + session.progressionBonusXPEarned) XP", tint: AppTheme.cardio, route: .cardio(session.id))
                }
                ForEach(quests) { completion in
                    calendarSummaryRow(icon: "checkmark.seal.fill", title: completion.dailyQuest?.title ?? "Quest completed", detail: "+\(completion.xpEarned) XP" + (completion.tokenEarned > 0 ? " · +\(completion.tokenEarned) token" : ""), tint: AppTheme.quest)
                }
                if hasRestDay {
                    calendarSummaryRow(icon: "moon.zzz.fill", title: "Rest day", detail: "Recovery logged", tint: AppTheme.rest)
                }
                ForEach(penalties) { penalty in
                    calendarSummaryRow(icon: "exclamationmark.triangle.fill", title: "Penalty", detail: "\(penalty.reason) · \(penalty.xpPenalty) XP", tint: AppTheme.penalty)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: AppTheme.cyan, emphasis: .active, padding: 12)
    }

    @ViewBuilder
    private func calendarSummaryRow(icon: String, title: String, detail: String, tint: Color, route: TrainingHistoryRoute? = nil) -> some View {
        let row = HStack(spacing: AppTheme.Spacing.s) {
            IconBadge(systemImage: icon, tint: tint, size: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer(minLength: 0)
            if route != nil {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .accessibilityHidden(true)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)

        if let route {
            Button {
                openEntry(route)
            } label: {
                row
            }
            .buttonStyle(.plain)
        } else {
            row
        }
    }

    private var monthCells: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: visibleMonth),
              let days = calendar.range(of: .day, in: .month, for: visibleMonth) else { return [] }
        let firstWeekday = calendar.component(.weekday, from: interval.start)
        let blanks = [Date?](repeating: nil, count: (firstWeekday - calendar.firstWeekday + 7) % 7)
        let dates = days.compactMap { day in
            calendar.date(byAdding: .day, value: day - 1, to: interval.start)
                .map { calendar.startOfDay(for: $0) }
        }.map(Optional.some)
        return blanks + dates
    }

    private var monthRows: [[Date?]] {
        var cells = monthCells
        let remainder = cells.count % 7
        if remainder != 0 {
            cells.append(contentsOf: [Date?](repeating: nil, count: 7 - remainder))
        }

        return stride(from: 0, to: cells.count, by: 7).map { startIndex in
            Array(cells[startIndex ..< min(startIndex + 7, cells.count)])
        }
    }

    private var dayTrainingCompletions: [TrainingCompletion] {
        trainingCompletions.filter { !$0.isReverted && calendar.isDate($0.completedAt, inSameDayAs: selectedDate) }
    }

    private var dayCardioSessions: [CardioSession] {
        cardioSessions.filter { !$0.isReverted && calendar.isDate($0.completedAt, inSameDayAs: selectedDate) }
    }

    private var dayQuestCompletions: [DailyQuestCompletion] {
        questCompletions.filter { !$0.isReverted && calendar.isDate($0.completedAt, inSameDayAs: selectedDate) }
    }

    private var dayPenalties: [PenaltyReport] {
        penalties.filter { !$0.isReverted && calendar.isDate($0.reportedDate, inSameDayAs: selectedDate) }
    }

    private func historyCard(title: String, subtitle: String, meta: String, icon: String, tint: Color, status: String) -> some View {
        HStack(alignment: .top, spacing: AppTheme.Spacing.m) {
            IconBadge(systemImage: icon, tint: tint, size: 40)

            VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(meta)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(AppTheme.textSecondary)
                Text(historyTimestamp(subtitle, status: status))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.textSecondary)
                .padding(.top, AppTheme.Spacing.xs)
                .accessibilityHidden(true)
        }
        .hunterPanel(tint: tint, padding: AppTheme.Spacing.m)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func historyTimestamp(_ time: String, status: String) -> String {
        switch status {
        case "reverted", "completed": time
        case "perfect": "\(time) · Perfect completion"
        case "counted": "\(time) · Counts toward weekly target"
        case "optional": time
        default: "\(time) · \(historyStatusText(status).capitalized)"
        }
    }

    private func requestRollback(_ entry: TrainingHistoryEntry) {
        activeHistorySwipeID = nil
        pendingRollbackEntry = entry
    }

    private func rollbackConfirmationMessage(for entry: TrainingHistoryEntry) -> String {
        switch entry {
        case let .strength(completion):
            let title = completion.trainingProtocol?.title ?? "this strength training entry"
            return "Rollback \(title)? XP, tokens, exercise progress, and related ledger values will be recalculated."
        case let .cardio(session):
            return "Rollback \(session.cardioType.capitalized) cardio from \(session.completedAt.formatted(date: .abbreviated, time: .shortened))? XP, tokens, cardio progress, and related ledger values will be recalculated."
        case let .system(log):
            if revertableCorrectionTarget(for: log) != nil {
                return "Revert this correction entry? The previous strength log values will be restored and the ledger will be recalculated."
            }
            return "Rollback \(log.title)? This will revert the linked history record and recalculate the activity ledger."
        }
    }

    private func canRollback(_ entry: TrainingHistoryEntry) -> Bool {
        switch entry {
        case let .strength(completion):
            return canRollbackTraining(completion)
        case let .cardio(session):
            return !session.isReverted
        case let .system(log):
            if revertableCorrectionTarget(for: log) != nil {
                return true
            }
            guard let target = rollbackTarget(for: log) else { return false }
            if case let .training(completion) = target {
                return canRollbackTraining(completion)
            }
            return true
        }
    }

    private func canRollbackTraining(_ completion: TrainingCompletion) -> Bool {
        HistoryRollbackService.canRollbackTraining(completion, from: trainingCompletions)
    }

    @MainActor
    private func rollback(_ entry: TrainingHistoryEntry) {
        do {
            switch entry {
            case let .strength(completion):
                try HistoryRollbackService.apply(.training(completion), modelContext: modelContext)
            case let .cardio(session):
                try HistoryRollbackService.apply(.cardio(session), modelContext: modelContext)
            case let .system(log):
                if let completion = revertableCorrectionTarget(for: log) {
                    try StrengthHistoryCorrectionService.revert(log, completion: completion, modelContext: modelContext)
                } else if let target = rollbackTarget(for: log) {
                    try HistoryRollbackService.apply(target, linkedLog: log, modelContext: modelContext)
                }
            }
        } catch {
            rollbackErrorMessage = error.localizedDescription
        }
    }

    private func rollbackTarget(for log: ActivityLog) -> HistoryRollbackService.Target? {
        guard !log.isReverted else { return nil }
        guard let sourceType = log.sourceType, let sourceID = log.sourceID, let id = UUID(uuidString: sourceID) else {
            return legacyRollbackTarget(for: log)
        }
        switch sourceType {
        case "training":
            return trainingCompletions.first(where: { $0.id == id && !$0.isReverted }).map { .training($0) }
        case "cardio":
            return cardioSessions.first(where: { $0.id == id && !$0.isReverted }).map { .cardio($0) }
        case "quest":
            return questCompletions.first(where: { $0.id == id && !$0.isReverted }).map { .quest($0) }
        case "reward":
            return rewardRedemptions.first(where: { $0.id == id && !$0.isReverted }).map { .reward($0) }
        case "penalty":
            return penalties.first(where: { $0.id == id && !$0.isReverted }).map { .penalty($0) }
        default:
            return nil
        }
    }

    private func legacyRollbackTarget(for log: ActivityLog) -> HistoryRollbackService.Target? {
        switch log.type {
        case "questCompleted":
            questCompletions.first {
                !$0.isReverted &&
                    $0.dailyQuest?.title == log.title &&
                    calendar.isDate($0.completedAt, inSameDayAs: log.date) &&
                    $0.xpEarned == log.xpDelta &&
                    $0.tokenEarned == log.tokenDelta
            }.map { .quest($0) }
        case "rewardRedeemed":
            rewardRedemptions.first {
                !$0.isReverted &&
                    $0.rewardTitle == log.title &&
                    calendar.isDate($0.redeemedAt, inSameDayAs: log.date) &&
                    -$0.costTokens == log.tokenDelta
            }.map { .reward($0) }
        case "penaltyReported":
            penalties.first {
                !$0.isReverted &&
                    calendar.isDate($0.reportedDate, inSameDayAs: log.date) &&
                    $0.xpPenalty == log.xpDelta
            }.map { .penalty($0) }
        default:
            nil
        }
    }

    private func historyStatusText(_ status: String) -> String {
        switch status {
        case "reverted": "reverted"
        case "perfect": "perfect"
        case "completed": "completed"
        case "counted": "counted"
        case "optional": "optional"
        case "trainingCompleted": "training completed"
        case "cardioCompleted": "cardio completed"
        case "questCompleted": "quest completed"
        case "penaltyReported": "penalty reported"
        case "restDay": "rest day"
        case "rewardRedeemed": "reward redeemed"
        case "trainingCorrected": "training corrected"
        case "trainingCorrectionReverted": "correction reverted"
        case "ledgerRolledBack": "rolled back"
        case "progressImported": "progress imported"
        case "progressReset": "progress reset"
        case "progressRecalculated": "progress recalculated"
        default:
            readableHistoryStatus(status)
        }
    }

    private func readableHistoryStatus(_ status: String) -> String {
        status.reduce(into: "") { result, character in
            if character.isUppercase, !result.isEmpty {
                result.append(" ")
            }
            result.append(character.lowercased())
        }
    }

    private func logs(for completion: TrainingCompletion) -> [ExerciseSetLog] {
        setLogs
            .filter { $0.trainingCompletion?.id == completion.id && $0.wasCompleted }
            .sorted {
                if $0.exerciseName == $1.exerciseName {
                    return $0.setNumber < $1.setNumber
                }
                return $0.exerciseName < $1.exerciseName
            }
    }

    private func systemLogMeta(for log: ActivityLog) -> String {
        var parts: [String] = []
        if log.xpDelta != 0 {
            parts.append("XP \(log.xpDelta >= 0 ? "+" : "")\(log.xpDelta)")
        }
        if log.tokenDelta != 0 {
            parts.append("Tokens \(log.tokenDelta >= 0 ? "+" : "")\(log.tokenDelta)")
        }
        return parts.isEmpty ? (log.details ?? "System event") : parts.joined(separator: " • ")
    }

    private func revertableCorrectionTarget(for log: ActivityLog) -> TrainingCompletion? {
        StrengthHistoryCorrectionService.revertableCompletion(
            for: log,
            completions: trainingCompletions,
            activityLogs: activityLogs
        )
    }

    private func systemLogIcon(for type: String) -> String {
        switch type {
        case "trainingCompleted": "checkmark.seal.fill"
        case "cardioCompleted": "heart.fill"
        case "questCompleted": "checklist.checked"
        case "penaltyReported": "exclamationmark.triangle.fill"
        case "rewardRedeemed": "gift.fill"
        case "restDay": "moon.zzz.fill"
        case "trainingCorrectionReverted": "arrow.uturn.backward"
        case "ledgerRolledBack": "arrow.uturn.backward.circle.fill"
        default: "doc.text.fill"
        }
    }

    private func systemLogTint(for log: ActivityLog) -> Color {
        if log.xpDelta < 0 || log.type == "penaltyReported" {
            return AppTheme.danger
        }
        switch log.type {
        case "trainingCompleted": return AppTheme.strength
        case "cardioCompleted": return AppTheme.cyan
        case "questCompleted": return AppTheme.quest
        case "rewardRedeemed": return AppTheme.rankGold
        case "restDay": return AppTheme.rest
        case "trainingCorrected": return AppTheme.purple
        case "trainingCorrectionReverted": return AppTheme.warning
        case "ledgerRolledBack": return AppTheme.warning
        default: return AppTheme.textSecondary
        }
    }
}

private enum HistoryFilter: String, CaseIterable, Identifiable {
    case all
    case strength
    case cardio
    case quests
    case system

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .all: "All"
        case .strength: "Strength"
        case .cardio: "Cardio"
        case .quests: "Quests"
        case .system: "System"
        }
    }

    var icon: String {
        switch self {
        case .all: "square.grid.2x2.fill"
        case .strength: "dumbbell.fill"
        case .cardio: "heart.fill"
        case .quests: "checklist"
        case .system: "doc.text.fill"
        }
    }

    var tint: Color {
        switch self {
        case .all: AppTheme.purple
        case .strength: AppTheme.strength
        case .cardio: AppTheme.cardio
        case .quests: AppTheme.quest
        case .system: AppTheme.textSecondary
        }
    }

    func matches(_ entry: TrainingHistoryEntry) -> Bool {
        switch (self, entry) {
        case (.all, _): true
        case (.strength, .strength): true
        case (.cardio, .cardio): true
        case let (.quests, .system(log)): log.type == ActivityLogType.questCompleted.rawValue
        case let (.system, .system(log)): log.type != ActivityLogType.questCompleted.rawValue
        default: false
        }
    }
}

private extension View {
    func historyListRowStyle(top: CGFloat = 8, bottom: CGFloat = 8) -> some View {
        listRowInsets(EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}
