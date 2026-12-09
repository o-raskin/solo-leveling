import Foundation
import UserNotifications

@MainActor
protocol NotificationScheduling {
    func authorizationStatus() async -> UNAuthorizationStatus
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool
    func add(_ request: UNNotificationRequest) async throws
    func removePendingNotificationRequests(withIdentifiers identifiers: [String])
    func removeDeliveredNotifications(withIdentifiers identifiers: [String])
}

extension UNUserNotificationCenter: NotificationScheduling {
    func authorizationStatus() async -> UNAuthorizationStatus {
        await notificationSettings().authorizationStatus
    }
}

enum RestTimerNotificationService {
    private static let identifier = "shadowfit.rest-timer.finished"

    static func requestAuthorizationIfNeeded(center: any NotificationScheduling = UNUserNotificationCenter.current()) async {
        guard await center.authorizationStatus() == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    static func scheduleRestFinishedNotification(
        after seconds: TimeInterval, exerciseName: String,
        center: any NotificationScheduling = UNUserNotificationCenter.current()
    ) async {
        switch await center.authorizationStatus() {
        case .authorized, .provisional, .ephemeral:
            break
        default:
            return
        }
        guard !Task.isCancelled else { return }

        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = "Rest complete"
        content.body = "\(exerciseName): next set is ready."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        do {
            try await center.add(request)
        } catch {
            #if DEBUG
            print("Failed to schedule rest timer notification: \(error.localizedDescription)")
            #endif
        }
    }

    static func cancelRestFinishedNotification(center: any NotificationScheduling = UNUserNotificationCenter.current()) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }
}

enum DailyReminderAuthorizationState {
    case notDetermined
    case authorized
    case denied
}

enum DailyReminderNotificationService {
    static let identifier = "shadowfit.daily-log-reminder"

    static func reminderDateComponents(hour: Int = 23, minute: Int = 0) -> DateComponents {
        var components = DateComponents()
        components.calendar = Calendar.current
        components.hour = min(max(hour, 0), 23)
        components.minute = min(max(minute, 0), 59)
        return components
    }

    static func authorizationState(center: any NotificationScheduling = UNUserNotificationCenter.current()) async -> DailyReminderAuthorizationState {
        switch await center.authorizationStatus() {
        case .authorized, .provisional, .ephemeral:
            return .authorized
        case .denied:
            return .denied
        default:
            return .notDetermined
        }
    }

    static func sync(
        enabled: Bool, hour: Int = 23, minute: Int = 0,
        center: any NotificationScheduling = UNUserNotificationCenter.current()
    ) async -> DailyReminderAuthorizationState {
        if enabled {
            return await schedule(hour: hour, minute: minute, center: center)
        }
        cancel(center: center)
        return await authorizationState(center: center)
    }

    static func schedule(
        hour: Int = 23, minute: Int = 0,
        center: any NotificationScheduling = UNUserNotificationCenter.current()
    ) async -> DailyReminderAuthorizationState {
        let state = await requestAuthorizationIfNeeded(center: center)
        guard state == .authorized else {
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            return state
        }

        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = "Daily check-in"
        content.body = "Log workouts, quests, or a rest day before the day ends."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: reminderDateComponents(hour: hour, minute: minute),
            repeats: true
        )
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        do {
            try await center.add(request)
        } catch {
            #if DEBUG
            print("Failed to schedule daily reminder notification: \(error.localizedDescription)")
            #endif
        }
        return state
    }

    static func cancel(center: any NotificationScheduling = UNUserNotificationCenter.current()) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }

    private static func requestAuthorizationIfNeeded(center: any NotificationScheduling) async -> DailyReminderAuthorizationState {
        switch await center.authorizationStatus() {
        case .authorized, .provisional, .ephemeral:
            return .authorized
        case .denied:
            return .denied
        case .notDetermined:
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            return granted ? .authorized : .denied
        default:
            return .notDetermined
        }
    }
}
