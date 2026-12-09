import Foundation

#if canImport(ActivityKit)
    import ActivityKit

    nonisolated struct RestTimerActivityAttributes: ActivityAttributes {
        struct ContentState: Codable, Hashable {
            var startedAt: Date
            var endsAt: Date
        }

        var exerciseName: String
        var completedSetNumber: Int
    }
#endif
