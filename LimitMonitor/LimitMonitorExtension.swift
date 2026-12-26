import DeviceActivity
import Foundation

final class LimitMonitorExtension: DeviceActivityMonitor {
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        guard event == .goalExceeded else { return }
        var streak = Store.shared.streak
        streak.markExceeded(on: .now)
        Store.shared.streak = streak
    }
}
