import Foundation
import Testing
@testable import solo_leveling

struct NotificationTests {
    @Test func dailyReminderUsesDefaultElevenPMTrigger() {
        let components = DailyReminderNotificationService.reminderDateComponents()

        #expect(components.hour == 23)
        #expect(components.minute == 0)
    }

    @Test func dailyReminderClampsInvalidTriggerTime() {
        let early = DailyReminderNotificationService.reminderDateComponents(hour: -1, minute: -10)
        let late = DailyReminderNotificationService.reminderDateComponents(hour: 24, minute: 90)

        #expect(early.hour == 0)
        #expect(early.minute == 0)
        #expect(late.hour == 23)
        #expect(late.minute == 59)
    }
}
