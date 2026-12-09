@testable import solo_leveling
import Testing
import UserNotifications

@MainActor
struct NotificationDeliveryTests {
    @Test func restSchedulingDoesNotPromptAndReplacingItUpdatesTheSameRequest() async throws {
        let center = RecordingNotificationCenter(status: .notDetermined)
        await RestTimerNotificationService.scheduleRestFinishedNotification(after: 120, exerciseName: "Squat", center: center)
        #expect(center.permissionRequests == 0)
        #expect(center.pending.isEmpty)

        await RestTimerNotificationService.requestAuthorizationIfNeeded(center: center)
        #expect(center.permissionRequests == 1)
        await RestTimerNotificationService.scheduleRestFinishedNotification(after: 120, exerciseName: "Squat", center: center)
        await RestTimerNotificationService.scheduleRestFinishedNotification(after: 135, exerciseName: "Squat", center: center)

        let rest = try #require(center.pending.values.first)
        let trigger = try #require(rest.trigger as? UNTimeIntervalNotificationTrigger)
        #expect(center.pending.count == 1)
        #expect(trigger.timeInterval == 135 && !trigger.repeats)
        #expect(rest.content.body.contains("Squat"))
        RestTimerNotificationService.cancelRestFinishedNotification(center: center)
        #expect(center.pending.isEmpty)
        #expect(center.clearedDelivered.contains(rest.identifier))
    }

    @Test func disablingDailyReminderLeavesRestAlertAlone() async throws {
        let center = RecordingNotificationCenter(status: .provisional)
        await RestTimerNotificationService.scheduleRestFinishedNotification(after: 0, exerciseName: "Row", center: center)
        let rest = try #require(center.pending.values.first)
        #expect((rest.trigger as? UNTimeIntervalNotificationTrigger)?.timeInterval == 1)

        let state = await DailyReminderNotificationService.sync(enabled: true, hour: 19, minute: 25, center: center)
        #expect(state == .authorized)
        let daily = try #require(center.pending[DailyReminderNotificationService.identifier])
        let trigger = try #require(daily.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.repeats && trigger.dateComponents.hour == 19 && trigger.dateComponents.minute == 25)

        _ = await DailyReminderNotificationService.sync(enabled: false, center: center)
        #expect(center.pending.keys.sorted() == [rest.identifier])
        #expect(center.clearedDelivered == [daily.identifier])
        #expect(center.permissionRequests == 0)
    }

    @Test func deniedReminderPermissionDoesNotLeavePendingAlerts() async {
        let center = RecordingNotificationCenter(status: .notDetermined, grantsPermission: false)
        let state = await DailyReminderNotificationService.sync(enabled: true, center: center)
        #expect(state == .denied)
        #expect(center.permissionRequests == 1)
        #expect(center.pending.isEmpty)

        _ = await DailyReminderNotificationService.sync(enabled: true, center: center)
        #expect(center.permissionRequests == 1)
    }

    private final class RecordingNotificationCenter: NotificationScheduling {
        var status: UNAuthorizationStatus
        var grantsPermission: Bool
        var permissionRequests = 0
        var pending: [String: UNNotificationRequest] = [:]
        var clearedDelivered: [String] = []

        init(status: UNAuthorizationStatus, grantsPermission: Bool = true) {
            self.status = status
            self.grantsPermission = grantsPermission
        }

        func authorizationStatus() async -> UNAuthorizationStatus {
            status
        }

        func requestAuthorization(options _: UNAuthorizationOptions) async throws -> Bool {
            permissionRequests += 1
            status = grantsPermission ? .authorized : .denied
            return grantsPermission
        }

        func add(_ request: UNNotificationRequest) async throws {
            pending[request.identifier] = request
        }

        func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {
            for identifier in identifiers {
                pending.removeValue(forKey: identifier)
            }
        }

        func removeDeliveredNotifications(withIdentifiers identifiers: [String]) {
            clearedDelivered.append(contentsOf: identifiers)
        }
    }
}
