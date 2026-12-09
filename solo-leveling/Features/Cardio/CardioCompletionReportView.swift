import SwiftData
import SwiftUI

struct CardioCompletionResult: Identifiable {
    let id = UUID()
    let cardioType: String
    let durationMinutes: Int
    let distanceKm: Double?
    let averageSpeedKmh: Double?
    let paceSecondsPerKm: Int?
    let averageHeartRateBPM: Int?
    let totalAscentMeters: Double?
    let calories: Double?
    let incline: Double?
    let perceivedEffort: Int
    let sessionXP: Int
    let progressionBonusXP: Int
    let masteryXP: Int
    let masteryProgressionXP: Int
    let tokenReward: Int
    let questBonusXP: Int
    let questTokenReward: Int
    let countedTowardWeeklyTarget: Bool
    let weeklyCountAfter: Int
    let messages: [String]

    var totalXP: Int {
        sessionXP + progressionBonusXP + questBonusXP
    }

    var totalTokens: Int {
        tokenReward + questTokenReward
    }
}

struct CardioCompletionReportView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let result: CardioCompletionResult
    let onReturn: () -> Void

    private var activity: CardioActivityDefinition {
        CardioActivityDefinition.definition(for: result.cardioType)
    }

    private var statsLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.Spacing.s))
            : AnyLayout(HStackLayout(alignment: .top, spacing: AppTheme.Spacing.s))
    }

    private var weeklyProgress: String {
        if result.countedTowardWeeklyTarget {
            return "Counted · \(result.weeklyCountAfter) of 2"
        }
        if result.weeklyCountAfter >= 2 {
            return "Already complete"
        }
        return "\(result.weeklyCountAfter) of 2 · Sessions of 20+ min count"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                ResultHeroCard(
                    title: "Cardio saved",
                    subtitle: "\(activity.title) · \(result.durationMinutes) min",
                    icon: activity.icon,
                    tint: AppTheme.cardio
                )

                statsLayout {
                    if let distance = result.distanceKm {
                        StatTile(value: String(format: "%.2f", distance), label: "Kilometers", icon: "point.topleft.down.to.point.bottomright.curvepath.fill", tint: AppTheme.cardio)
                    }
                    if activity.id == "cycling", let speed = result.averageSpeedKmh {
                        StatTile(value: String(format: "%.1f", speed), label: "Average km/h", icon: "speedometer", tint: AppTheme.warning)
                    } else if let pace = result.paceSecondsPerKm {
                        StatTile(value: "\(pace / 60):\(String(format: "%02d", pace % 60))", label: "Pace / km", icon: "stopwatch.fill", tint: AppTheme.warning)
                    }
                    StatTile(value: "+\(result.masteryXP)", label: "Mastery XP", icon: "chart.line.uptrend.xyaxis", tint: AppTheme.purple)
                }

                ResultSectionCard(title: "Session", icon: "waveform.path.ecg", tint: AppTheme.cardio) {
                    DetailRow(title: "XP earned", value: "+\(result.totalXP)", tint: AppTheme.purple)
                    if result.totalTokens > 0 {
                        DetailRow(title: "Reward tokens", value: "+\(result.totalTokens)", tint: AppTheme.rankGold)
                    }
                    DetailRow(title: "Weekly target", value: weeklyProgress, tint: result.countedTowardWeeklyTarget ? AppTheme.success : AppTheme.textSecondary)
                    DetailRow(title: "Perceived effort", value: "\(result.perceivedEffort) / 10")
                    if let speed = result.averageSpeedKmh, activity.id != "cycling" {
                        DetailRow(title: "Average speed", value: String(format: "%.2f km/h", speed))
                    }
                    if let ascent = result.totalAscentMeters {
                        DetailRow(title: "Total ascent", value: String(format: "%.0f m", ascent))
                    }
                    if let heartRate = result.averageHeartRateBPM {
                        DetailRow(title: "Average heart rate", value: "\(heartRate) BPM")
                    }
                    if let calories = result.calories {
                        DetailRow(title: "Calories", value: String(format: "%.0f kcal", calories))
                    }
                    if let incline = result.incline {
                        DetailRow(title: "Average incline", value: String(format: "%.1f%%", incline))
                    }
                }

                ResultSectionCard(title: "XP Breakdown", icon: "chart.bar.fill", tint: AppTheme.warning) {
                    DetailRow(title: "Session rank XP", value: "+\(result.sessionXP)", tint: AppTheme.warning)
                    DetailRow(title: "Weekly / PR bonus", value: "+\(result.progressionBonusXP)", tint: AppTheme.warning)
                    DetailRow(title: "Activity mastery", value: "+\(result.masteryXP)", tint: AppTheme.purple)
                    if result.masteryProgressionXP > 0 {
                        DetailRow(title: "Mastery PR bonus", value: "+\(result.masteryProgressionXP)", tint: AppTheme.purple)
                    }
                    DetailRow(title: "Tokens", value: "+\(result.totalTokens)", tint: AppTheme.rankGold)
                    if result.questBonusXP > 0 {
                        DetailRow(title: "Scheduled quest", value: "+\(result.questBonusXP)", tint: AppTheme.quest)
                    }
                    if !result.messages.isEmpty {
                        Divider().overlay(AppTheme.hairline)
                        ForEach(result.messages.prefix(5), id: \.self) { message in
                            Label(message, systemImage: "sparkles")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.warning)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .hunterScreenPadding()
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryActionButton(title: "Done", systemImage: "checkmark", action: onReturn)
                .accessibilityIdentifier("cardioReturnButton")
                .hunterScreenPadding(vertical: AppTheme.Spacing.s)
                .background(.bar)
        }
        .shadowFitBackground()
        .presentationBackground(AppTheme.abyss)
    }
}
