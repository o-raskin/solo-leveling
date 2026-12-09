import Foundation

#if canImport(ActivityKit)
import ActivityKit
#endif

@MainActor
enum RestTimerLiveActivityService {
    static func startRestTimer(
        exerciseName: String,
        completedSetNumber: Int,
        startedAt: Date,
        duration: TimeInterval
    ) async {
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        await endActiveRestTimers()

        let endsAt = startedAt.addingTimeInterval(duration)
        let attributes = RestTimerActivityAttributes(
            exerciseName: exerciseName,
            completedSetNumber: completedSetNumber
        )
        let state = RestTimerActivityAttributes.ContentState(startedAt: startedAt, endsAt: endsAt)
        let content = ActivityContent(state: state, staleDate: endsAt)

        do {
            _ = try Activity<RestTimerActivityAttributes>.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
        } catch {
            #if DEBUG
            print("Failed to start rest timer Live Activity: \(error.localizedDescription)")
            #endif
        }
        #endif
    }

    static func endActiveRestTimers() async {
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }

        for activity in Activity<RestTimerActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }
}

