import DeviceActivity
import Foundation
import UserNotifications

final class LimitMonitorExtension: DeviceActivityMonitor {
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        switch event {
        case .goalExceeded: markExceeded()
        case .goalNear: warn()
        default: break
        }
    }

    private func markExceeded() {
        var streak = Store.shared.streak
        streak.markExceeded(on: .now)
        Store.shared.streak = streak
    }

    private func warn() {
        let store = Store.shared
        let today = StreakLog.key(for: .now)
        guard store.warnsNearLimit, store.lastWarningDay != today, !store.streak.exceededDays.contains(today) else { return }
        store.lastWarningDay = today

        let content = UNMutableNotificationContent()
        content.title = String(localized: "10 minutes left")
        content.body = String(localized: "You are close to your daily goal.")
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "goalNear", content: content, trigger: nil))
    }
}
