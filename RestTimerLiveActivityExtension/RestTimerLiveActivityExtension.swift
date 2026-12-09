import ActivityKit
import SwiftUI
import WidgetKit

private enum LiveTheme {
    static let background = Color(red: 0.039, green: 0.059, blue: 0.094)
    static let accent = Color(red: 0.67, green: 0.85, blue: 1.00)
    static let textSecondary = Color(red: 0.74, green: 0.79, blue: 0.87)
}

struct RestTimerLiveActivityExtension: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestTimerActivityAttributes.self) { context in
            RestTimerLiveActivityLockScreenView(context: context)
                .activityBackgroundTint(LiveTheme.background)
                .activitySystemActionForegroundColor(LiveTheme.accent)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("Rest", systemImage: "timer")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LiveTheme.accent)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    countdownText(context: context)
                        .font(.title2.monospacedDigit().weight(.heavy))
                        .foregroundStyle(.white)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(context.attributes.exerciseName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(LiveTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                        RestTimerProgress(context: context)
                    }
                }
            } compactLeading: {
                Image(systemName: "timer")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(LiveTheme.accent)
                    .accessibilityHidden(true)
            } compactTrailing: {
                countdownText(context: context)
                    .font(.caption.monospacedDigit().weight(.heavy))
                    .foregroundStyle(LiveTheme.accent)
                    .frame(maxWidth: 44)
            } minimal: {
                ProgressView(timerInterval: context.state.startedAt ... context.state.endsAt, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    Image(systemName: "timer")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(LiveTheme.accent)
                }
                .progressViewStyle(.circular)
                .tint(LiveTheme.accent)
                .accessibilityLabel("Workout rest timer")
            }
            .keylineTint(LiveTheme.accent)
        }
    }

    private func countdownText(context: ActivityViewContext<RestTimerActivityAttributes>) -> some View {
        Text(timerInterval: context.state.startedAt ... context.state.endsAt, countsDown: true)
            .multilineTextAlignment(.trailing)
            .lineLimit(1)
            .minimumScaleFactor(0.68)
    }
}

private struct RestTimerProgress: View {
    let context: ActivityViewContext<RestTimerActivityAttributes>

    var body: some View {
        ProgressView(timerInterval: context.state.startedAt ... context.state.endsAt, countsDown: true) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.linear)
        .tint(LiveTheme.accent)
        .accessibilityHidden(true)
    }
}

private struct RestTimerLiveActivityLockScreenView: View {
    let context: ActivityViewContext<RestTimerActivityAttributes>
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacks = dynamicTypeSize.isAccessibilitySize
        let layout = stacks
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))

        VStack(alignment: .leading, spacing: 8) {
            layout {
                Label("Rest timer", systemImage: "timer")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(LiveTheme.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(timerInterval: context.state.startedAt ... context.state.endsAt, countsDown: true)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .multilineTextAlignment(stacks ? .leading : .trailing)
                    .frame(width: stacks ? nil : 94, alignment: stacks ? .leading : .trailing)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(context.attributes.exerciseName)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(2)
                Text("Set \(context.attributes.completedSetNumber) complete")
                    .font(.footnote)
                    .foregroundStyle(LiveTheme.textSecondary)
            }
            RestTimerProgress(context: context)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@main
struct RestTimerLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        RestTimerLiveActivityExtension()
    }
}
