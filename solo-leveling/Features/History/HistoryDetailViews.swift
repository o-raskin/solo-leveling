import SwiftData
import SwiftUI

struct CardioHistoryDetailView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let session: CardioSession

    private var totalXP: Int {
        session.xpEarned + session.progressionBonusXPEarned
    }

    private var activity: CardioActivityDefinition {
        CardioActivityDefinition.definition(for: session.cardioType)
    }

    private var countsTowardTarget: Bool {
        !session.isReverted && session.countedTowardMandatoryWeeklyTarget
    }

    private var weeklyStatus: String {
        if session.isReverted {
            return "Rolled back"
        }
        return countsTowardTarget ? "Counted" : "Did not count"
    }

    private var metricsLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.Spacing.s))
            : AnyLayout(HStackLayout(alignment: .top, spacing: AppTheme.Spacing.s))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                ResultHeroCard(
                    title: "\(activity.title) Cardio",
                    subtitle: session.completedAt.formatted(date: .complete, time: .shortened),
                    icon: activity.icon,
                    tint: session.isReverted ? AppTheme.locked : AppTheme.cardio,
                    eyebrow: session.isReverted ? "Rolled back" : "Cardio session"
                )

                metricsLayout {
                    StatTile(value: "\(session.durationMinutes) min", label: "Duration", icon: "timer", tint: AppTheme.cardio)
                    StatTile(value: "+\(totalXP)", label: session.isReverted ? "Original XP" : "Account XP", icon: "bolt.fill", tint: AppTheme.purple)
                    StatTile(value: "+\(session.masteryXPEarned)", label: session.isReverted ? "Original mastery XP" : "Mastery XP", icon: "chart.line.uptrend.xyaxis", tint: AppTheme.cardio)
                }

                ResultSectionCard(title: "Session Metrics", icon: "waveform.path.ecg", tint: AppTheme.cardio) {
                    if let distance = session.distanceKm {
                        DetailRow(title: "Distance", value: String(format: "%.2f km", distance))
                    }
                    if let speed = session.averageSpeedKmh {
                        DetailRow(title: "Average speed", value: String(format: "%.2f km/h", speed))
                    }
                    if let pace = session.averagePaceSecondsPerKm {
                        DetailRow(title: "Pace", value: "\(pace / 60):\(String(format: "%02d", pace % 60)) / km")
                    }
                    if let ascent = session.totalAscentMeters {
                        DetailRow(title: "Total ascent", value: String(format: "%.0f m", ascent))
                    }
                    if let heartRate = session.averageHeartRateBPM {
                        DetailRow(title: "Average heart rate", value: "\(heartRate) BPM")
                    }
                    if let calories = session.calories {
                        DetailRow(title: "Calories", value: String(format: "%.0f kcal", calories))
                    }
                    if let incline = session.incline {
                        DetailRow(title: "Incline", value: String(format: "%.1f%%", incline))
                    }
                    if let effort = session.perceivedEffortRPE {
                        DetailRow(title: "Perceived effort", value: "\(effort) / 10")
                    }
                    DetailRow(title: "Weekly target", value: weeklyStatus, tint: countsTowardTarget ? AppTheme.success : AppTheme.textSecondary)
                }

                if let notes = session.notes, !notes.isEmpty {
                    ResultSectionCard(title: "Notes", icon: "note.text", tint: AppTheme.textSecondary) {
                        Text(notes)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                ResultSectionCard(title: "XP breakdown", icon: "chart.bar.fill", tint: AppTheme.warning) {
                    DetailRow(title: "Session rank XP", value: "+\(session.xpEarned)", tint: AppTheme.warning)
                    DetailRow(title: "Weekly / PR bonus", value: "+\(session.progressionBonusXPEarned)", tint: AppTheme.warning)
                    DetailRow(title: "Activity mastery", value: "+\(session.masteryXPEarned)", tint: AppTheme.cardio)
                }
            }
            .hunterScreenPadding()
        }
        .scrollIndicators(.hidden)
        .hunterDetailScreen(title: "\(activity.title) Cardio", subtitle: session.completedAt.formatted(date: .abbreviated, time: .omitted))
    }
}

struct SystemHistoryDetailView: View {
    let log: ActivityLog

    private var tint: Color {
        if log.isReverted {
            return AppTheme.locked
        }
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
        default: return AppTheme.textSecondary
        }
    }

    private var icon: String {
        switch log.type {
        case "trainingCompleted": "checkmark.seal.fill"
        case "cardioCompleted": "heart.fill"
        case "questCompleted": "checklist.checked"
        case "penaltyReported": "exclamationmark.triangle.fill"
        case "rewardRedeemed": "gift.fill"
        case "restDay": "moon.zzz.fill"
        case "trainingCorrected": "slider.horizontal.3"
        case "ledgerRolledBack", "trainingCorrectionReverted": "arrow.uturn.backward.circle.fill"
        default: "doc.text.fill"
        }
    }

    private var readableType: String {
        log.type.reduce(into: "") { result, character in
            if character.isUppercase, !result.isEmpty {
                result.append(" ")
            }
            result.append(result.isEmpty ? Character(character.uppercased()) : Character(character.lowercased()))
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                ResultHeroCard(
                    title: log.title,
                    subtitle: log.date.formatted(date: .complete, time: .shortened),
                    icon: icon,
                    tint: tint,
                    eyebrow: log.isReverted ? "Rolled back" : readableType
                )

                HStack(spacing: AppTheme.Spacing.m) {
                    StatTile(value: "\(log.xpDelta >= 0 ? "+" : "")\(log.xpDelta)", label: "XP delta", icon: "bolt.fill", tint: log.xpDelta < 0 ? AppTheme.danger : AppTheme.purple)
                    StatTile(value: "\(log.tokenDelta >= 0 ? "+" : "")\(log.tokenDelta)", label: "Tokens", icon: "hexagon.fill", tint: log.tokenDelta < 0 ? AppTheme.danger : AppTheme.rankGold)
                }

                if log.revertedAt != nil || log.details?.isEmpty == false {
                    ResultSectionCard(title: "Details", icon: "doc.text.fill", tint: tint) {
                        if let revertedAt = log.revertedAt {
                            DetailRow(title: "Rolled back", value: revertedAt.formatted(date: .abbreviated, time: .shortened), tint: AppTheme.warning)
                        }
                        if let details = log.details, !details.isEmpty {
                            Text(details)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .hunterScreenPadding()
        }
        .scrollIndicators(.hidden)
        .hunterDetailScreen(title: "Ledger Entry")
    }
}
