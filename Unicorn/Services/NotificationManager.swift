import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error { print("[Notifications] Permission error: \(error)") }
            if granted { self.scheduleDailyReminder() }
        }
    }

    func scheduleDailyReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["unicorn.daily"])

        let content = UNMutableNotificationContent()
        content.title = "🦄 New Crisis at Your Startup"
        content.body = "A new dilemma awaits. Will you make the expert move or play it safe?"
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = Constants.dailyNotificationHour
        dateComponents.minute = Constants.dailyNotificationMinute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "unicorn.daily", content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("[Notifications] Schedule error: \(error)") }
        }
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
