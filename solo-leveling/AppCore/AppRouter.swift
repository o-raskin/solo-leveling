import Foundation
import Observation

enum AppTab: Hashable {
    case dashboard
    case training
    case quests
    case history
    case profile
}

/// Identifies the strength protocol shown in the full-screen workout session.
struct WorkoutLaunch: Identifiable, Equatable {
    let id: UUID
}

/// App-wide navigation state shared by the tab shell, dashboard shortcuts and the workout session.
@Observable
final class AppRouter {
    static let shared = AppRouter()

    var selectedTab: AppTab = .dashboard
    var activeWorkout: WorkoutLaunch?
    var questBoardShowsWeekly = false
    var requestedHistoryDate: Date?

    /// Bumped whenever a workout draft is saved or removed so "resume" affordances refresh.
    private(set) var draftRevision = 0

    func openWorkout(protocolID: UUID) {
        activeWorkout = WorkoutLaunch(id: protocolID)
    }

    func closeWorkout() {
        activeWorkout = nil
        draftDidChange()
    }

    func openHistory(on date: Date) {
        requestedHistoryDate = date
        selectedTab = .history
    }

    func draftDidChange() {
        draftRevision &+= 1
    }
}
