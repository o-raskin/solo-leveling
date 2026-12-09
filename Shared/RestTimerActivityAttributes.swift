import ActivityKit
import Foundation

struct RestTimerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var startedAt: Date
        var endsAt: Date
    }

    var exerciseName: String
    var completedSetNumber: Int
}
