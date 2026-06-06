import Foundation
import UserNotifications

class NotificationManager {
    private let center = UNUserNotificationCenter.current()

    static let sleepCategoryIdentifier = "SLEEP_MODE_CATEGORY"
    
    func setupCategories() {
        let category = UNNotificationCategory(
            identifier: NotificationManager.sleepCategoryIdentifier,
            actions: [],
            intentIdentifiers: [],
            options: .customDismissAction
        )
        center.setNotificationCategories([category])
    }
    
    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("Notification auth error: \(error.localizedDescription)")
            }
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }
    
    func scheduleSleepReminder(atHour: Int, minute: Int, sleepTimeStr: String, completion: @escaping (Bool) -> Void) {
        center.removePendingNotificationRequests(withIdentifiers: ["sleep_prep_reminder"])
        
        let content = UNMutableNotificationContent()
        content.title = "Пора готовиться ко сну 🌙"
        content.body = "Вы засыпаете в \(sleepTimeStr), пора готовиться ко сну."
        content.sound = .default

        content.categoryIdentifier = NotificationManager.sleepCategoryIdentifier
        
        var dateComponents = DateComponents()
        dateComponents.hour = atHour
        dateComponents.minute = minute
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(
            identifier: "sleep_prep_reminder",
            content: content,
            trigger: trigger
        )
        
        center.add(request) { error in
            if let error = error {
                print("Schedule error: \(error.localizedDescription)")
                completion(false)
            } else {
                completion(true)
            }
        }
    }
    
    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }
}
