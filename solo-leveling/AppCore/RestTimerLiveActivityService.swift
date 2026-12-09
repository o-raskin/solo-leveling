import Foundation

#if os(iOS) && canImport(ActivityKit)
    import ActivityKit
#endif

@MainActor
protocol RestTimerActivityControlling {
    var isEnabled: Bool { get }
    func endAll() async
    func start(exerciseName: String, completedSetNumber: Int, startedAt: Date, endsAt: Date) throws
}

@MainActor
enum RestTimerLiveActivityService {
    static func startRestTimer(
        exerciseName: String,
        completedSetNumber: Int,
        startedAt: Date,
        duration: TimeInterval,
        controller: (any RestTimerActivityControlling)? = nil
    ) async {
        let controller = controller ?? SystemRestTimerActivityController()
        guard controller.isEnabled, duration.isFinite, duration > 0, !Task.isCancelled else { return }
        await controller.endAll()
        guard !Task.isCancelled else { return }

        do {
            try controller.start(
                exerciseName: exerciseName,
                completedSetNumber: completedSetNumber,
                startedAt: startedAt,
                endsAt: startedAt.addingTimeInterval(duration)
            )
        } catch {
            #if DEBUG
                print("Failed to start rest timer Live Activity: \(error.localizedDescription)")
            #endif
        }
    }

    static func endActiveRestTimers(controller: (any RestTimerActivityControlling)? = nil) async {
        await (controller ?? SystemRestTimerActivityController()).endAll()
    }
}

private struct SystemRestTimerActivityController: RestTimerActivityControlling {
    var isEnabled: Bool {
        #if os(iOS) && canImport(ActivityKit)
            ActivityAuthorizationInfo().areActivitiesEnabled
        #else
            false
        #endif
    }

    func endAll() async {
        #if os(iOS) && canImport(ActivityKit)
            for activity in Activity<RestTimerActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        #endif
    }

    func start(exerciseName: String, completedSetNumber: Int, startedAt: Date, endsAt: Date) throws {
        #if os(iOS) && canImport(ActivityKit)
            let attributes = RestTimerActivityAttributes(exerciseName: exerciseName, completedSetNumber: completedSetNumber)
            let state = RestTimerActivityAttributes.ContentState(startedAt: startedAt, endsAt: endsAt)
            let content = ActivityContent(state: state, staleDate: endsAt)
            _ = try Activity<RestTimerActivityAttributes>.request(attributes: attributes, content: content, pushType: nil)
        #endif
    }
}
