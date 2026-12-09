import SwiftData
import SwiftUI

struct DashboardView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingProtocol.orderIndex) private var protocols: [TrainingProtocol]
    @Query private var exercises: [TrainingExercise]
    @Query private var trainingCompletions: [TrainingCompletion]
    @Query private var cardioSessions: [CardioSession]
    @Query private var quests: [DailyQuest]
    @Query private var questCompletions: [DailyQuestCompletion]
    @Query private var activityLogs: [ActivityLog]
    @Query private var penalties: [PenaltyReport]
    @State private var date = Date.now
    @State private var showCardioLog = false
    @State private var showPenalty = false
    @State private var showRestDay = false
    private let router = AppRouter.shared
    private let cardioTarget = 2

    var body: some View {
        let restLogged = activityLogs.contains { log in
            log.type == ActivityLogType.restDay.rawValue && !log.isReverted && Calendar.current.isDate(log.date, inSameDayAs: date)
        }
        NavigationStack {
            ScrollView {
                if let profile = profiles.first {
                    content(profile: profile, restLogged: restLogged)
                        .frame(maxWidth: 560)
                        .hunterScreenPadding()
                } else {
                    ProgressView()
                        .tint(AppTheme.cyan)
                        .frame(maxWidth: .infinity, minHeight: 240)
                        .accessibilityLabel("Loading Today")
                }
            }
            .hunterRootScreen(title: "Today", subtitle: date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if let profile = profiles.first {
                        NavigationLink {
                            RankProgressionView(profile: profile)
                        } label: {
                            Text("\(profile.rankCode)-rank")
                                .font(.subheadline.weight(.semibold))
                        }
                        .accessibilityLabel("Rank \(profile.rankCode), level \(profile.level)")
                        .accessibilityHint("Opens rank progression")
                        .accessibilityIdentifier("dashboardStatusCard")
                    }
                }
            }
            .sheet(isPresented: $showCardioLog) { CardioLogView() }
            .sheet(isPresented: $showPenalty) { PenaltyReportView() }
            .sheet(isPresented: $showRestDay) { RestDayReportView() }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in date = .now }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    date = .now
                }
            }
        }
    }

    private func content(profile: UserProfile, restLogged: Bool) -> some View {
        let week = weekActivity()
        let strength = ProgressionService.weeklyStrengthProgress(
            protocols: protocols,
            completions: trainingCompletions,
            currentTrainingIndex: profile.currentTrainingIndex,
            date: date
        )
        let cardio = ProgressionService.weeklyCardioSessions(from: cardioSessions, date: date)
            .filter(\.countedTowardMandatoryWeeklyTarget).count
        let training = protocols.first { $0.trainingNumber == profile.currentTrainingIndex }
        let draft = draftSummary(for: training)
        let loggedToday = week.first { $0.hasTraining && Calendar.current.isDate($0.date, inSameDayAs: date) }
        let planIsDue = loggedToday == nil && !restLogged
        let recommendedTraining = draft != nil || (planIsDue && !strength.isComplete) ? training : nil
        let recommendsCardio = recommendedTraining == nil && planIsDue && cardio < cardioTarget

        return VStack(alignment: .leading, spacing: AppTheme.Spacing.xl) {
            VStack(spacing: AppTheme.Spacing.s) {
                nextAction(
                    training: recommendedTraining,
                    draft: draft,
                    loggedToday: loggedToday,
                    strength: strength,
                    recommendsCardio: recommendsCardio,
                    restLogged: restLogged
                )
                loggingShortcuts(restLogged: restLogged, includesCardio: !recommendsCardio)
            }
            dailyQuests
            weeklyProgress(strength: strength, cardio: cardio, days: week)
            progressShortcuts(profile: profile)
        }
    }

    @ViewBuilder
    private func nextAction(
        training: TrainingProtocol?,
        draft: WorkoutDraftSummary?,
        loggedToday: DayActivity?,
        strength: StrengthWeekProgress,
        recommendsCardio: Bool,
        restLogged: Bool
    ) -> some View {
        if let training {
            let gateNumber = training.trainingNumber.formatted(.number.precision(.integerLength(2)))
            let title = training.title == "Training \(training.trainingNumber)" ? "Strength workout" : training.title
            TodayActionCard(
                context: draft == nil ? "Gate \(gateNumber) · Week \(training.weekNumber)" : "Gate \(gateNumber) · In progress",
                title: title,
                detail: workoutDetail(training: training, draft: draft),
                actionTitle: draft == nil ? "Start workout" : "Resume workout",
                showsGate: true
            ) { router.openWorkout(protocolID: training.id) }
        } else if let loggedToday {
            let sessions = loggedToday.strength + loggedToday.cardio
            TodayActionCard(
                title: "Training logged today",
                detail: sessions == 1 ? "1 session saved" : "\(sessions.formatted()) sessions saved",
                actionTitle: "View today’s activity"
            ) { router.openHistory(on: loggedToday.date) }
        } else if restLogged {
            TodayActionCard(
                title: "Rest day",
                detail: "Recovery logged for today.",
                actionTitle: "View daily quests"
            ) { openDailyQuests() }
        } else if recommendsCardio {
            TodayActionCard(
                title: "Cardio",
                detail: "Sessions of 20 minutes or more count toward this week’s goal.",
                actionTitle: "Log cardio"
            ) { showCardioLog = true }
        } else if strength.isComplete {
            TodayActionCard(
                title: "Weekly goals complete",
                actionTitle: "View daily quests"
            ) { openDailyQuests() }
        } else {
            TodayActionCard(
                title: "Training plan",
                detail: "No upcoming strength workout is scheduled.",
                actionTitle: "Open training"
            ) { router.selectedTab = .training }
        }
    }

    private func loggingShortcuts(restLogged: Bool, includesCardio: Bool) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AppTheme.Spacing.s))
            : AnyLayout(HStackLayout(spacing: AppTheme.Spacing.s))

        return layout {
            if includesCardio {
                SecondaryActionButton(title: "Log cardio", systemImage: "heart", tint: AppTheme.cardio) {
                    showCardioLog = true
                }
                .accessibilityIdentifier("dashboardLogCardio")
            }
            if !restLogged {
                SecondaryActionButton(title: "Mark rest day", systemImage: "moon", tint: AppTheme.rest) {
                    showRestDay = true
                }
                .accessibilityIdentifier("dashboardRestDay")
            }
        }
    }

    private func draftSummary(for training: TrainingProtocol?) -> WorkoutDraftSummary? {
        _ = router.draftRevision
        return training.flatMap { WorkoutDraftSummary.load(for: $0) }
    }

    private func workoutDetail(training: TrainingProtocol, draft: WorkoutDraftSummary?) -> String {
        if let draft, draft.loggedSets > 0 {
            return draft.loggedSets == 1 ? "1 set logged" : "\(draft.loggedSets) sets logged"
        }

        let count = exercises.count { $0.trainingProtocol?.id == training.id }
        var details = [count == 1 ? "1 exercise" : "\(count) exercises"]
        if let minutes = training.estimatedDurationMinutes {
            details.append("About \(minutes) min")
        }
        return details.joined(separator: " · ")
    }

    private func weeklyProgress(strength: StrengthWeekProgress, cardio: Int, days: [DayActivity]) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
            SectionHeader(title: "This week")

            VStack(spacing: 0) {
                Button {
                    router.selectedTab = .training
                } label: {
                    TodayRow(
                        title: "Strength",
                        systemImage: "dumbbell",
                        value: strength.required > 0 ? "\(strength.completed) of \(strength.required) sessions" : "No sessions planned",
                        complete: strength.isComplete,
                        progress: strength.required > 0 ? Double(strength.completed) / Double(strength.required) : nil,
                        tint: AppTheme.strength
                    )
                }
                .buttonStyle(HunterPressStyle(scale: 1))
                .accessibilityHint("Opens your training plan")
                .accessibilityIdentifier("dashboardStrengthGate")

                Divider().overlay(AppTheme.hairline)

                TodayRow(
                    title: "Cardio",
                    systemImage: "heart",
                    value: "\(min(cardio, cardioTarget)) of \(cardioTarget) sessions",
                    complete: cardio >= cardioTarget,
                    progress: Double(cardio) / Double(cardioTarget),
                    tint: AppTheme.cardio,
                    showsDisclosure: false
                )
                .accessibilityElement(children: .combine)

                if !days.isEmpty {
                    Divider().overlay(AppTheme.hairline)
                    TodayActivityStrip(days: days, today: date, onOpenDay: router.openHistory(on:))
                        .padding(.vertical, AppTheme.Spacing.m)
                }

                Divider().overlay(AppTheme.hairline)

                Button {
                    showPenalty = true
                } label: {
                    TodayRow(title: "Report missed training", systemImage: "exclamationmark.triangle")
                }
                .buttonStyle(HunterPressStyle(scale: 1))
                .accessibilityIdentifier("dashboardReportMissedTraining")
            }
            .hunterPanel(padding: AppTheme.Spacing.m)
        }
    }

    private func weekActivity() -> [DayActivity] {
        let calendar = ProgressionService.mondayFirstCalendar()
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        let activity = HunterInsights.activityByDay(
            trainingCompletions: trainingCompletions.filter { interval.contains($0.completedAt) },
            cardioSessions: cardioSessions.filter { interval.contains($0.completedAt) },
            questCompletions: questCompletions.filter { interval.contains($0.completedAt) },
            activityLogs: activityLogs.filter { interval.contains($0.date) },
            penalties: penalties.filter { interval.contains($0.reportedDate) },
            calendar: calendar
        )
        return HunterInsights.week(containing: date, activity: activity, calendar: calendar)
    }

    @ViewBuilder
    private var dailyQuests: some View {
        let daily = quests.filter { $0.isActive && $0.cadence != QuestCadence.weekly.rawValue }
        if !daily.isEmpty {
            let completionsToday = questCompletions.filter {
                !$0.isReverted && Calendar.current.isDate($0.completedAt, inSameDayAs: date)
            }
            let completed = daily.count {
                DailyQuestService.isCompletedForCadence($0, completions: completionsToday, now: date)
            }

            Button(action: openDailyQuests) {
                TodayRow(
                    title: "Daily quests",
                    systemImage: "checklist",
                    value: "\(completed) of \(daily.count) complete",
                    complete: completed == daily.count,
                    progress: Double(completed) / Double(daily.count),
                    tint: AppTheme.quest
                )
                .hunterPanel(padding: AppTheme.Spacing.m)
            }
            .buttonStyle(HunterPressStyle(scale: 1))
            .accessibilityHint("Opens daily quests")
            .accessibilityIdentifier("dashboardQuestBoard")
        }
    }

    private func openDailyQuests() {
        router.questBoardShowsWeekly = false
        router.selectedTab = .quests
    }

    private func progressShortcuts(profile: UserProfile) -> some View {
        VStack(spacing: 0) {
            NavigationLink {
                RewardsView(wrapInNavigation: false)
            } label: {
                TodayRow(title: "Rewards", systemImage: "gift", value: profile.rewardTokens == 1 ? "1 token" : "\(profile.rewardTokens) tokens", tint: AppTheme.token)
            }
            .buttonStyle(HunterPressStyle(scale: 1))
            .accessibilityIdentifier("dashboardRewardTokensCard")

            if profile.penaltyDebt > 0 {
                Divider().overlay(AppTheme.hairline)

                TodayRow(
                    title: "Penalty debt",
                    systemImage: "exclamationmark.triangle",
                    value: profile.penaltyDebt.formatted(),
                    tint: AppTheme.penalty,
                    showsDisclosure: false
                )
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("dashboardPenaltyCard")
            }
        }
        .hunterPanel(padding: AppTheme.Spacing.m)
    }
}

// MARK: - Today presentation

private struct TodayActionCard: View {
    var context: String?
    let title: String
    var detail: String?
    let actionTitle: String
    var showsGate = false
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
            VStack(alignment: .leading, spacing: 5) {
                if let context {
                    SystemLabel(text: context)
                }
                Text(title)
                    .font(.hudLargeTitle)
                    .foregroundStyle(AppTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            PrimaryActionButton(title: actionTitle, systemImage: "arrow.right", action: action)
                .accessibilityIdentifier("todayPrimaryAction")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: AppTheme.cyan, emphasis: showsGate ? .hero : .standard)
    }
}

private struct TodayRow: View {
    let title: String
    let systemImage: String
    var value: String?
    var complete = false
    var progress: Double?
    var tint: Color = AppTheme.cyan
    var showsDisclosure = true

    var body: some View {
        HStack(spacing: AppTheme.Spacing.m) {
            IconBadge(systemImage: complete ? "checkmark" : systemImage, tint: complete ? AppTheme.success : tint, size: 32)

            VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: AppTheme.Spacing.s) {
                        titleText.fixedSize(horizontal: true, vertical: false)
                        Spacer(minLength: 0)
                        valueText.fixedSize(horizontal: true, vertical: false)
                    }

                    VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                        titleText
                        valueText
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let progress {
                    HunterProgressBar(progress: progress, tint: complete ? AppTheme.success : tint, height: 4)
                        .accessibilityHidden(true)
                }
            }

            if showsDisclosure {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(AppTheme.textMuted)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, AppTheme.Spacing.s)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private var titleText: some View {
        Text(title)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(AppTheme.textPrimary)
    }

    @ViewBuilder
    private var valueText: some View {
        if let value {
            Text(value)
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}

private struct TodayActivityStrip: View {
    let days: [DayActivity]
    let today: Date
    let onOpenDay: (Date) -> Void
    private let calendar = ProgressionService.mondayFirstCalendar()
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            DisclosureGroup {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
                    ForEach(days) { day in
                        Button {
                            onOpenDay(day.date)
                        } label: {
                            Text(accessibilityText(for: day))
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens this day in History")
                    }
                }
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, AppTheme.Spacing.s)
            } label: {
                Text("\(days.count(where: \.isActive)) active days this week")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        } else {
            HStack(spacing: 2) {
                ForEach(days) { day in
                    Button {
                        onOpenDay(day.date)
                    } label: {
                        dayMark(day)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(accessibilityText(for: day))
                    .accessibilityHint("Opens this day in History")
                }
            }
        }
    }

    private func dayMark(_ day: DayActivity) -> some View {
        let isToday = calendar.isDate(day.date, inSameDayAs: today)
        return VStack(spacing: AppTheme.Spacing.xs) {
            Text(day.date.formatted(.dateTime.weekday(.abbreviated)))
                .font(.caption2.weight(isToday ? .bold : .medium))
                .foregroundStyle(isToday ? AppTheme.cyan : AppTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Image(systemName: symbol(for: day))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(tint(for: day))
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(isToday ? AppTheme.cyan.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: AppTheme.Radius.chip))
        .contentShape(Rectangle())
    }

    private func symbol(for day: DayActivity) -> String {
        if day.strength > 0, day.cardio > 0 {
            return "bolt.heart.fill"
        }
        if day.hasTraining {
            return day.strength > 0 ? "dumbbell.fill" : "heart.fill"
        }
        if day.restDay {
            return "moon.fill"
        }
        if day.quests > 0 {
            return "checkmark"
        }
        if day.penalty {
            return "exclamationmark"
        }
        return "minus"
    }

    private func tint(for day: DayActivity) -> Color {
        if day.strength > 0, day.cardio > 0 {
            return AppTheme.cyan
        }
        if day.strength > 0 {
            return AppTheme.strength
        }
        if day.cardio > 0 {
            return AppTheme.cardio
        }
        if day.restDay {
            return AppTheme.rest
        }
        if day.quests > 0 {
            return AppTheme.quest
        }
        if day.penalty {
            return AppTheme.penalty
        }
        return AppTheme.textMuted
    }

    private func accessibilityText(for day: DayActivity) -> String {
        var parts = [day.date.formatted(.dateTime.weekday(.wide))]
        if calendar.isDate(day.date, inSameDayAs: today) {
            parts.append("today")
        }
        if day.strength > 0 {
            parts.append("strength")
        }
        if day.cardio > 0 {
            parts.append("cardio")
        }
        if day.restDay {
            parts.append("rest day")
        }
        if day.quests > 0 {
            parts.append("\(day.quests) quests")
        }
        if day.penalty {
            parts.append("penalty")
        }
        if !day.isActive, !day.penalty {
            parts.append("no activity")
        }
        return parts.joined(separator: ", ")
    }
}

/// Flavor titles for each hunter rank.
enum HunterTitles {
    static func title(for rankCode: String) -> String {
        switch rankCode {
        case "S": "Apex Hunter"
        case "A": "Elite Hunter"
        case "B": "Raid Vanguard"
        case "C": "Seasoned Hunter"
        case "D": "Gate Runner"
        default: "Awakened Hunter"
        }
    }
}
