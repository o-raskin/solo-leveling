import Charts
import SwiftData
import SwiftUI

struct CardioProgressionView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(sort: \CardioProgress.cardioXP, order: .reverse) private var progressRecords: [CardioProgress]

    private var entries: [CardioActivityProgressEntry] {
        let standardIDs = Set(CardioActivityDefinition.standard.map(\.id))
        let standardEntries = CardioActivityDefinition.standard.map { definition in
            CardioActivityProgressEntry(
                definition: definition,
                progress: progressRecords.first {
                    $0.cardioType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == definition.id
                }
            )
        }
        let customEntries = progressRecords
            .filter {
                !standardIDs.contains($0.cardioType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
            }
            .map {
                CardioActivityProgressEntry(
                    definition: CardioActivityDefinition.definition(for: $0.cardioType),
                    progress: $0
                )
            }

        return (standardEntries + customEntries).sorted {
            let leftTracked = $0.progress?.completionsCount ?? 0
            let rightTracked = $1.progress?.completionsCount ?? 0
            if (leftTracked > 0) != (rightTracked > 0) {
                return leftTracked > 0
            }
            if leftTracked != rightTracked {
                return leftTracked > rightTracked
            }
            return $0.definition.title < $1.definition.title
        }
    }

    private var trackedCount: Int {
        entries.filter { ($0.progress?.completionsCount ?? 0) > 0 }.count
    }

    private var totalSessions: Int {
        progressRecords.reduce(0) { $0 + $1.completionsCount }
    }

    private var totalXP: Int {
        progressRecords.reduce(0) { $0 + $1.cardioXP }
    }

    private var statsLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.Spacing.s))
            : AnyLayout(HStackLayout(alignment: .top, spacing: AppTheme.Spacing.s))
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
                statsLayout {
                    StatTile(value: "\(trackedCount)/\(entries.count)", label: "Tracked", icon: "figure.run", tint: AppTheme.cardio)
                    StatTile(value: "\(totalSessions)", label: "Sessions", icon: "heart.fill", tint: AppTheme.danger)
                    StatTile(value: totalXP.formatted(.number.notation(.compactName)), label: "Mastery XP", icon: "bolt.fill", tint: AppTheme.purple)
                }
                .padding(.bottom, 6)

                ForEach(entries) { entry in
                    NavigationLink {
                        CardioProgressDetailView(entry: entry)
                    } label: {
                        CardioProgressCard(entry: entry)
                    }
                    .buttonStyle(HunterPressStyle(scale: 0.985))
                }
            }
            .hunterScreenPadding()
        }
        .scrollIndicators(.hidden)
        .hunterDetailScreen(title: "Cardio Mastery", subtitle: "Each activity keeps its own rank")
    }
}

private struct CardioProgressCard: View {
    let entry: CardioActivityProgressEntry

    private var progress: CardioProgress? {
        entry.progress
    }

    private var rankCode: String {
        progress?.rankCode ?? "E"
    }

    private var tint: Color {
        AppTheme.rankTint(rankCode)
    }

    private var isTracked: Bool {
        (progress?.completionsCount ?? 0) > 0
    }

    private var mastery: ExerciseMasteryProgress {
        ProgressionService.exerciseMasteryProgress(for: progress?.cardioXP ?? 0)
    }

    private var recordText: String {
        if entry.definition.id == "hiking", let ascent = progress?.bestAscentMeters {
            return String(format: "Best ascent %.0f m", ascent)
        }
        if let distance = progress?.bestDistanceKm {
            return String(format: "Best distance %.2f km", distance)
        }
        if let duration = progress?.bestDurationMinutes {
            return "Longest session \(duration) min"
        }
        return "No sessions logged"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: AppTheme.Spacing.m) {
                IconBadge(systemImage: entry.definition.icon, tint: isTracked ? AppTheme.cardio : AppTheme.locked, size: 42, filled: isTracked)
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.definition.title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(recordText)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if isTracked {
                    RankChip(rankCode: rankCode, size: 26)
                }
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .accessibilityHidden(true)
            }
            if isTracked {
                HunterProgressBar(progress: mastery.progress, tint: tint, height: 5)
            }
        }
        .hunterPanel(tint: isTracked ? tint : AppTheme.locked)
        .opacity(isTracked ? 1 : 0.7)
    }
}

private struct CardioProgressDetailView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let entry: CardioActivityProgressEntry
    @Query(sort: \CardioSession.completedAt) private var allSessions: [CardioSession]

    private var progress: CardioProgress? {
        entry.progress
    }

    private var rankCode: String {
        progress?.rankCode ?? "E"
    }

    private var tint: Color {
        AppTheme.rankTint(rankCode)
    }

    private var mastery: ExerciseMasteryProgress {
        ProgressionService.exerciseMasteryProgress(for: progress?.cardioXP ?? 0)
    }

    private var sessions: [CardioSession] {
        allSessions.filter {
            !$0.isReverted &&
                $0.cardioType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == entry.definition.id
        }
    }

    private var recordedDistances: [CardioSession] {
        sessions.filter { session in
            guard let distance = session.distanceKm else { return false }
            return distance.isFinite && distance > 0
        }
    }

    private var headerLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.Spacing.s))
            : AnyLayout(HStackLayout(spacing: AppTheme.Spacing.m))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                headerLayout {
                    RankEmblem(rankCode: rankCode, size: 76)
                    VStack(alignment: .leading, spacing: 6) {
                        SystemLabel(text: "Activity mastery", tint: tint)
                        Text(entry.definition.title)
                            .font(.hudTitle)
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("\(progress?.cardioXP ?? 0) XP · \(progress?.completionsCount ?? 0) sessions")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                        HunterProgressBar(progress: mastery.progress, tint: tint, height: 6)
                        Text(mastery.requiredXP.map { "\(max($0 - mastery.earnedXP, 0)) XP to next rank" } ?? "S-Rank mastery")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }
                .hunterPanel(tint: tint, emphasis: .hero, padding: 18)

                let distanceData = recordedDistances
                if distanceData.count >= 2 {
                    trendChart(points: distanceData, usesDistance: true)
                } else if sessions.count >= 2 {
                    trendChart(points: sessions, usesDistance: false)
                }

                ResultSectionCard(title: "Personal Records", icon: "trophy.fill", tint: AppTheme.rankGold) {
                    DetailRow(title: "Best distance", value: progress?.bestDistanceKm.map { String(format: "%.2f km", $0) } ?? "—")
                    DetailRow(title: "Longest duration", value: progress?.bestDurationMinutes.map { "\($0) min" } ?? "—")
                    if entry.definition.supportsAscent {
                        DetailRow(title: "Best ascent", value: progress?.bestAscentMeters.map { String(format: "%.0f m", $0) } ?? "—")
                        DetailRow(title: "Best effort distance", value: progress?.bestEffortDistanceKm.map { String(format: "%.2f km", $0) } ?? "—")
                    } else if ["running", "treadmill", "walking"].contains(entry.definition.id) {
                        DetailRow(title: "Best pace", value: progress?.bestPaceSecondsPerKm.map { "\($0 / 60):\(String(format: "%02d", $0 % 60)) / km" } ?? "—")
                    } else if entry.definition.id == "cycling" {
                        DetailRow(title: "Best speed", value: progress?.bestAverageSpeedKmh.map { String(format: "%.2f km/h", $0) } ?? "—")
                    }
                }

                ResultSectionCard(title: "Activity", icon: "calendar", tint: AppTheme.purple) {
                    DetailRow(title: "Sessions", value: "\(progress?.completionsCount ?? 0)")
                    DetailRow(title: "Best weekly volume", value: progress?.bestWeeklySessions.map(String.init) ?? "—")
                    DetailRow(title: "Last completed", value: progress?.lastCompletedAt?.formatted(date: .abbreviated, time: .omitted) ?? "Not logged yet")
                }
            }
            .hunterScreenPadding()
        }
        .scrollIndicators(.hidden)
        .hunterDetailScreen(title: entry.definition.title)
    }

    private func trendChart(points: [CardioSession], usesDistance: Bool) -> some View {
        let metric = usesDistance ? "Distance (km)" : "Duration (min)"
        let recent = points.suffix(20)
        let samples = recent.compactMap { session -> (session: CardioSession, value: Double)? in
            let value = usesDistance ? session.distanceKm : Double(session.durationMinutes)
            return value.map { (session, $0) }
        }
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: usesDistance ? "Distance trend" : "Duration trend", subtitle: "Last \(recent.count) sessions" + (usesDistance ? " with distance" : ""), tint: AppTheme.cardio)
            Chart(samples, id: \.session.id) { sample in
                AreaMark(x: .value("Date", sample.session.completedAt), y: .value(metric, sample.value))
                    .foregroundStyle(LinearGradient(colors: [AppTheme.cardio.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom))
                LineMark(x: .value("Date", sample.session.completedAt), y: .value(metric, sample.value))
                    .foregroundStyle(AppTheme.cardio)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                PointMark(x: .value("Date", sample.session.completedAt), y: .value(metric, sample.value))
                    .foregroundStyle(AppTheme.cardio)
                    .symbolSize(28)
            }
            .chartYAxisLabel(usesDistance ? "km" : "min")
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine().foregroundStyle(AppTheme.hairline)
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                        .foregroundStyle(AppTheme.textMuted)
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisGridLine().foregroundStyle(AppTheme.hairline)
                    AxisValueLabel().foregroundStyle(AppTheme.textMuted)
                }
            }
            .frame(height: 180)
            .hunterPanel(tint: AppTheme.cardio, padding: 14)
        }
    }
}
