import ActivityKit
import SwiftUI
import WidgetKit

struct RestTimerLiveActivityExtension: Widget {
    private let liveBackground = Color(red: 0.02, green: 0.025, blue: 0.06)
    private let liveSurface = Color(red: 0.09, green: 0.10, blue: 0.19)
    private let liveAccent = Color(red: 0.25, green: 0.92, blue: 1.00)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestTimerActivityAttributes.self) { context in
            RestTimerLiveActivityLockScreenView(context: context)
                .activityBackgroundTint(liveBackground)
                .activitySystemActionForegroundColor(.cyan)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    restStatus(context: context)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    countdownText(context: context)
                        .font(.title3.monospacedDigit().weight(.black))
                }

                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.attributes.exerciseName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
            } compactLeading: {
                countdownText(context: context)
                    .font(.caption2.monospacedDigit().weight(.black))
                    .foregroundStyle(liveAccent)
            } compactTrailing: {
                Text("S\(context.attributes.completedSetNumber)")
                    .font(.caption2.monospacedDigit().weight(.black))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            } minimal: {
                countdownText(context: context)
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundStyle(liveAccent)
            }
            .keylineTint(liveAccent)
        }
    }

    private func restStatus(context: ActivityViewContext<RestTimerActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("SYSTEM")
                .font(.caption2.weight(.black))
                .foregroundStyle(liveAccent)
            Text("Rest S\(context.attributes.completedSetNumber)")
                .font(.caption2.monospacedDigit().weight(.bold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
    }

    private func countdownText(context: ActivityViewContext<RestTimerActivityAttributes>) -> some View {
        Text(timerInterval: context.state.startedAt...context.state.endsAt, countsDown: true)
            .multilineTextAlignment(.trailing)
            .lineLimit(1)
            .minimumScaleFactor(0.68)
    }
}

private struct RestTimerLiveActivityLockScreenView: View {
    let context: ActivityViewContext<RestTimerActivityAttributes>
    private let liveBackground = Color(red: 0.02, green: 0.025, blue: 0.06)
    private let liveSurface = Color(red: 0.09, green: 0.10, blue: 0.19)
    private let liveAccent = Color(red: 0.25, green: 0.92, blue: 1.00)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.title2.weight(.black))
                    .foregroundStyle(liveBackground)
                    .frame(width: 48, height: 48)
                    .background(liveAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .shadow(color: liveAccent.opacity(0.45), radius: 16, y: 6)

                VStack(alignment: .leading, spacing: 4) {
                    Text("[System] Rest Gate")
                        .font(.caption.weight(.black))
                        .foregroundStyle(liveAccent)
                    Text(context.attributes.exerciseName)
                        .font(.headline.weight(.black))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Text("Set \(context.attributes.completedSetNumber) complete")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                Text(timerInterval: context.state.startedAt...context.state.endsAt, countsDown: true)
                    .font(.title2.monospacedDigit().weight(.black))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.trailing)
            }

            Capsule()
                .fill(
                    LinearGradient(
                        colors: [liveAccent.opacity(0.85), Color(red: 0.55, green: 0.30, blue: 1.00).opacity(0.70)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 3)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(liveSurface.opacity(0.95))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(liveAccent.opacity(0.38), lineWidth: 1)
        )
    }
}

@main
struct RestTimerLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        RestTimerLiveActivityExtension()
    }
}
