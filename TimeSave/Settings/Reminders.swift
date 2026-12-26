import Foundation
import UserNotifications

/// The daily summary. The warning before the limit is sent by the LimitMonitor extension.
enum Reminders {
    private static let summaryID = "dailySummary"
    private static let summaryHour = 21

    static var summaryTime: String {
        let date = Calendar.current.date(bySettingHour: summaryHour, minute: 0, second: 0, of: .now) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func setDailySummary(_ isOn: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [summaryID])
        guard isOn else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "See how your day went")
        content.body = String(localized: "Open TimeSave to see today's screen time.")
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: summaryHour), repeats: true)
        center.add(UNNotificationRequest(identifier: summaryID, content: content, trigger: trigger))
    }
}
