import Charts
import SwiftData
import SwiftUI

struct ProfileView: View {
    private enum Section: String, CaseIterable {
        case progress = "Progress"
        case records = "Records"
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var completions: [TrainingCompletion]
    @Query private var setLogs: [ExerciseSetLog]
    @Query private var cardioSessions: [CardioSession]
    @Query private var questCompletions: [DailyQuestCompletion]
    @Query private var penalties: [PenaltyReport]
    @Query(sort: \CardioProgress.cardioXP, order: .reverse) private var cardioProgress: [CardioProgress]
    @Query(sort: \ExerciseProgress.exerciseXP, order: .reverse) private var exerciseProgress: [ExerciseProgress]
    @Query(sort: \ActivityLog.createdAt, order: .reverse) private var activityLogs: [ActivityLog]
    @State private var showRenameAlert = false
    @State private var renameText = ""
    @State private var section = Section.progress

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.section) {
                    if let profile = profiles.first {
                        hunterCard(profile)
                        if dynamicTypeSize.isAccessibilitySize {
                            sectionPicker.pickerStyle(.menu)
                        } else {
                            sectionPicker.pickerStyle(.segmented)
                        }
                        switch section {
                        case .progress:
                            rankAndRewards(profile)
                            xpTrend
                            statusWindow(activity: activityDays)
                        case .records:
                            masterySection
                            lifetimeRecords(activity: activityDays)
                        }
                    } else {
                        HunterEmptyState(
                            systemImage: "person.crop.circle",
                            title: "Profile unavailable",
                            message: "Your progress appears when your profile is ready.",
                            tint: AppTheme.cyan
                        )
                    }
                }
                .hunterScreenPadding()
            }
            .hunterRootScreen(title: "Hunter Profile")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        ProfileSettingsView()
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                    .accessibilityIdentifier("profileSettingsButton")
                }
            }
            .alert("Rename Hunter", isPresented: $showRenameAlert) {
                TextField("Hunter name", text: $renameText)
                    .textInputAutocapitalization(.words)
                Button("Cancel", role: .cancel) { }
                Button("Save") {
                    let trimmed = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty, let profile = profiles.first else { return }
                    profile.displayName = String(trimmed.prefix(24))
                    HapticFeedback.success()
                }
                .disabled(renameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            } message: {
                Text("Use up to 24 characters.")
            }
        }
    }

    private var sectionPicker: some View {
        Picker("Profile section", selection: $section) {
            ForEach(Section.allCases, id: \.self) { section in
                Text(section.rawValue).tag(section)
            }
        }
        .accessibilityIdentifier("profileSectionPicker")
    }

    // MARK: Hunter card

    private func hunterCard(_ profile: UserProfile) -> some View {
        let level = profile.level
        let currentXP = profile.currentXP
        let rank = ProgressionService.rankCode(for: level)
        let tint = AppTheme.rankTint(rank)
        let needed = ProgressionService.xpNeeded(for: level)
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 16))
        return VStack(spacing: 16) {
            layout {
                RankEmblem(rankCode: rank, level: level, size: 96, animated: false)
                    .compositingGroup()
                    .accessibilityIdentifier("profileRankEmblem")
                VStack(alignment: .leading, spacing: 6) {
                    SystemLabel(text: HunterTitles.title(for: rank), tint: tint)
                    Button {
                        renameText = profile.displayName
                        showRenameAlert = true
                    } label: {
                        HStack(spacing: 6) {
                            Text(profile.displayName)
                                .font(.hudLargeTitle)
                                .foregroundStyle(AppTheme.textPrimary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Image(systemName: "pencil")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.textMuted)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Rename hunter, currently \(profile.displayName)")
                    .accessibilityIdentifier("renameHunterButton")
                    Text("\(profile.totalXP.formatted()) lifetime XP")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("\(max(needed - currentXP, 0).formatted()) XP to level \(level + 1)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.textSecondary)
                HunterProgressBar(progress: Double(currentXP) / Double(max(needed, 1)), height: 7)
                    .accessibilityHidden(true)
            }
        }
        .hunterPanel(tint: tint, emphasis: .hero, padding: 18)
    }

    // MARK: Status window

    private var activityDays: [Date: DayActivity] {
        HunterInsights.activityByDay(
            trainingCompletions: completions,
            cardioSessions: cardioSessions,
            questCompletions: questCompletions,
            activityLogs: activityLogs,
            penalties: penalties
        )
    }

    private func statusWindow(activity: [Date: DayActivity]) -> some View {
        let activeDays = activity.values.filter(\.isActive).count
        let restDays = activity.values.filter(\.restDay).count
        let recoveryQuests = questCompletions.filter {
            !$0.isReverted && ProgressionService.canonicalQuestCategory($0.dailyQuest?.category ?? "") == "recovery"
        }.count
        let stats = HunterInsights.stats(
            exerciseMasteryXP: exerciseProgress.reduce(0) { $0 + $1.exerciseXP },
            cardioMasteryXP: cardioProgress.reduce(0) { $0 + $1.cardioXP },
            activeDayCount: activeDays,
            perfectWorkouts: completions.filter { !$0.isReverted && $0.wasPerfectCompletion }.count,
            activePenalties: penalties.filter { !$0.isReverted }.count,
            restDays: restDays,
            recoveryQuestCompletions: recoveryQuests
        )
        let power = stats.reduce(0) { $0 + $1.value }

        return VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: "Hunter Attributes", tint: AppTheme.cyan) {
                Text("\(power) total")
                    .font(.caption.weight(.heavy).monospacedDigit())
                    .foregroundStyle(AppTheme.cyan)
            }
            VStack(spacing: 14) {
                ForEach(stats) { stat in
                    statRow(stat)
                }
            }
            .hunterPanel(tint: AppTheme.cyan)
        }
    }

    private func statRow(_ stat: HunterStat) -> some View {
        let tint = statTint(stat.code)
        return HStack(spacing: 12) {
            Text(stat.code)
                .font(.system(size: 13, weight: .black).width(.expanded))
                .foregroundStyle(tint)
                .frame(width: 42, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(stat.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Text("\(stat.value)")
                        .font(.metric(.title3))
                        .foregroundStyle(AppTheme.textPrimary)
                }
                HunterProgressBar(progress: stat.progressToNext, tint: tint, height: 5)
                Text(stat.source)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(stat.title) \(stat.value), \(stat.source)")
    }

    private func statTint(_ code: String) -> Color {
        switch code {
        case "STR": AppTheme.strength
        case "END": AppTheme.cardio
        case "DIS": AppTheme.purple
        default: AppTheme.recovery
        }
    }

    // MARK: XP trend

    private var xpTrend: some View {
        let weeks = HunterInsights.weeklyXP(
            trainingCompletions: completions,
            cardioSessions: cardioSessions,
            questCompletions: questCompletions
        )
        let thisWeek = weeks.last?.xp ?? 0
        let average = weeks.dropLast().isEmpty ? 0 : weeks.dropLast().reduce(0) { $0 + $1.xp } / weeks.dropLast().count
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: "Weekly XP", tint: AppTheme.purple)
            if weeks.allSatisfy({ $0.xp == 0 }) {
                HunterEmptyState(
                    systemImage: "chart.bar",
                    title: "No recent XP",
                    message: "Complete a workout, cardio session or quest to start your weekly trend.",
                    tint: AppTheme.purple
                )
            } else {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
                    Text("\(thisWeek.formatted()) XP this week")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                    Chart {
                        ForEach(weeks) { week in
                            BarMark(
                                x: .value("Week", week.weekStart, unit: .weekOfYear),
                                y: .value("XP", week.xp),
                                width: .ratio(0.6)
                            )
                            .cornerRadius(4)
                            .foregroundStyle(week.id == weeks.last?.id ? AppTheme.cyan : AppTheme.purple.opacity(0.58))
                        }
                        if average > 0 {
                            RuleMark(y: .value("Past weeks’ average", average))
                                .foregroundStyle(AppTheme.textMuted)
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { _ in
                            AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                    .chartYAxis {
                        AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                            AxisGridLine().foregroundStyle(AppTheme.hairline)
                            AxisValueLabel().foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                    .frame(height: 150)
                    .accessibilityLabel("XP by week")
                    if average > 0 {
                        Text("Past weeks’ average: \(average.formatted()) XP")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .hunterPanel(tint: AppTheme.purple, padding: 14)
            }
        }
    }

    // MARK: Lifetime records

    private func lifetimeRecords(activity: [Date: DayActivity]) -> some View {
        let activeDays = Set(activity.values.filter(\.isActive).map(\.date))
        let workouts = completions.filter { !$0.isReverted }.count
        let volume = HunterInsights.totalVolume(setLogs: setLogs)
        let distance = HunterInsights.cardioDistance(sessions: cardioSessions)
        let quests = questCompletions.filter { !$0.isReverted }.count
        let columns = [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 240 : 140), spacing: 12)]
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: "Lifetime Records", tint: AppTheme.rankGold)
            LazyVGrid(columns: columns, spacing: 12) {
                StatTile(value: workouts.formatted(), label: "Strength workouts", icon: "figure.strengthtraining.traditional", tint: AppTheme.strength)
                StatTile(value: WeightDisplay.volume(volume), label: "Volume lifted", icon: "scalemass.fill", tint: AppTheme.warning)
                StatTile(value: String(format: "%.1f km", distance), label: "Cardio distance", icon: "figure.run", tint: AppTheme.cardio)
                StatTile(value: quests.formatted(), label: "Quests completed", icon: "checklist.checked", tint: AppTheme.quest)
                StatTile(value: "\(HunterInsights.currentStreak(activeDays: activeDays))d", label: "Current streak", icon: "flame.fill", tint: AppTheme.danger)
                StatTile(value: "\(HunterInsights.bestStreak(activeDays: activeDays))d", label: "Best streak", icon: "crown.fill", tint: AppTheme.rankGold)
            }
        }
    }

    // MARK: Mastery

    private var masterySection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: "Mastery", tint: AppTheme.purple)
            VStack(spacing: 0) {
                navigationLink(title: "Exercise Mastery", subtitle: "Ranks and records by lift", icon: "dumbbell.fill", tint: AppTheme.strength) {
                    ExerciseProgressionView()
                }
                .accessibilityIdentifier("profileExerciseMastery")
                Divider().overlay(AppTheme.hairline)
                navigationLink(title: "Cardio Mastery", subtitle: "Ranks and trends by activity", icon: "figure.run", tint: AppTheme.cardio) {
                    CardioProgressionView()
                }
            }
            .hunterPanel(tint: AppTheme.purple, padding: 14)
        }
    }

    private func rankAndRewards(_ profile: UserProfile) -> some View {
        VStack(spacing: 0) {
            navigationLink(title: "Rank Ladder", subtitle: "E to S hunter progression", icon: "shield.lefthalf.filled", tint: AppTheme.cyan) {
                RankProgressionView(profile: profile)
            }
            Divider().overlay(AppTheme.hairline)
            navigationLink(title: "Rewards", subtitle: "\(profile.rewardTokens.formatted()) tokens available", icon: "hexagon.fill", tint: AppTheme.rankGold) {
                RewardsView(wrapInNavigation: false)
            }
        }
        .hunterPanel(padding: 14)
    }

    private func navigationLink<Destination: View>(title: String, subtitle: String, icon: String, tint: Color, @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            NavigationRowLabel(title: title, subtitle: subtitle, systemImage: icon, tint: tint)
                .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}
