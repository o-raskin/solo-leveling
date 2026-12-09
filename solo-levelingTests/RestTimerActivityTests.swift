import Foundation
@testable import solo_leveling
import Testing

@MainActor
struct RestTimerActivityTests {
    @Test func replacingAnActivityClosesThePreviousOneAndUsesTheAdjustedDeadline() async {
        let controller = RecordingController()
        let start = Date(timeIntervalSince1970: 1000)
        await RestTimerLiveActivityService.startRestTimer(
            exerciseName: "Squat", completedSetNumber: 2, startedAt: start, duration: 135, controller: controller
        )

        #expect(controller.events == ["end", "start"])
        #expect(controller.exerciseName == "Squat")
        #expect(controller.setNumber == 2)
        #expect(controller.deadline == start.addingTimeInterval(135))

        await RestTimerLiveActivityService.endActiveRestTimers(controller: controller)
        #expect(controller.events == ["end", "start", "end"])
    }

    @Test func disabledLiveActivitiesAndInvalidDurationsDoNotCreateAnActivity() async {
        let controller = RecordingController()
        controller.isEnabled = false
        await RestTimerLiveActivityService.startRestTimer(
            exerciseName: "Squat", completedSetNumber: 1, startedAt: .now, duration: 120, controller: controller
        )
        controller.isEnabled = true
        await RestTimerLiveActivityService.startRestTimer(
            exerciseName: "Squat", completedSetNumber: 1, startedAt: .now, duration: 0, controller: controller
        )
        #expect(controller.events.isEmpty)
    }

    @Test func cancelledReplacementDoesNotStartAnotherActivity() async {
        let controller = RecordingController()
        controller.cancelsReplacement = true
        let replacement = Task {
            await RestTimerLiveActivityService.startRestTimer(
                exerciseName: "Squat", completedSetNumber: 1, startedAt: .now, duration: 120, controller: controller
            )
        }
        await replacement.value
        #expect(controller.events == ["end"])
    }

    private final class RecordingController: RestTimerActivityControlling {
        var isEnabled = true
        var cancelsReplacement = false
        var events: [String] = []
        var exerciseName: String?
        var setNumber: Int?
        var deadline: Date?

        func endAll() async {
            events.append("end")
            if cancelsReplacement {
                withUnsafeCurrentTask { $0?.cancel() }
            }
        }

        func start(exerciseName: String, completedSetNumber: Int, startedAt _: Date, endsAt: Date) throws {
            events.append("start")
            self.exerciseName = exerciseName
            setNumber = completedSetNumber
            deadline = endsAt
        }
    }
}
