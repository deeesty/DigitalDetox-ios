import SwiftUI
import UserNotifications

@main
struct DigitalDetoxApp: App {
    private let notificationDelegate = NotificationDelegate()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
