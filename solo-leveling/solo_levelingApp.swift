import SwiftUI
import SwiftData
import UserNotifications

@main
struct solo_levelingApp: App {
    private let notificationDelegate = NotificationPresentationDelegate()

    var sharedModelContainer: ModelContainer = {
        do {
            if UITestSession.isEnabled {
                return try UITestSession.makeContainer()
            }
            return try ShadowFitModelContainerFactory.make()
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }

    init() {
        UNUserNotificationCenter.current().delegate = notificationDelegate
    }
}
