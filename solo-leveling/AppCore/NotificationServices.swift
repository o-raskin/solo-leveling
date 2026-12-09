import Foundation
import UserNotifications

enum RestTimerNotificationService {
    private static let identifier = "shadowfit.rest-timer.finished"

    static func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    static func scheduleRestFinishedNotification(after seconds: TimeInterval, exerciseName: String) async {
        let center = UNUserNotificationCenter.current()
        await requestAuthorizationIfNeeded()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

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

    static func cancelRestFinishedNotification() {
        let center = UNUserNotificationCenter.current()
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

    static func authorizationState() async -> DailyReminderAuthorizationState {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return .authorized
        case .denied:
            return .denied
        default:
            return .notDetermined
        }
    }

    static func sync(enabled: Bool, hour: Int = 23, minute: Int = 0) async -> DailyReminderAuthorizationState {
        if enabled {
            return await schedule(hour: hour, minute: minute)
        }
        cancel()
        return await authorizationState()
    }

    static func schedule(hour: Int = 23, minute: Int = 0) async -> DailyReminderAuthorizationState {
        let center = UNUserNotificationCenter.current()
        let state = await requestAuthorizationIfNeeded()
        guard state == .authorized else {
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            return state
        }

        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = "Daily check-in"
        content.body = "Log quests, training, nutrition, and recovery before the day ends."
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

    static func cancel() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }

    private static func requestAuthorizationIfNeeded() async -> DailyReminderAuthorizationState {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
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
