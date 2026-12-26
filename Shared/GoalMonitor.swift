@preconcurrency import DeviceActivity
@preconcurrency import FamilyControls
import Foundation

extension DeviceActivityName {
    static let dailyGoal = Self("dailyGoal")
}

extension DeviceActivityEvent.Name {
    static let goalExceeded = Self("goalExceeded")
    static let goalNear = Self("goalNear")
}

/// Asks the system to report when distracting apps get close to the daily goal or go over it.
enum GoalMonitor {
    static let warningMinutes = 10

    static func stop() {
        DeviceActivityCenter().stopMonitoring([.dailyGoal])
    }

    static func restart(store: Store = .shared) throws {
        let center = DeviceActivityCenter()
        center.stopMonitoring([.dailyGoal])

        let distracting = store.categories.filter { $0.kind == .distracting && $0.countsInTotal }.map(\.selection)
        let apps = distracting.reduce(into: Set()) { $0.formUnion($1.applicationTokens) }
        let appleCategories = distracting.reduce(into: Set()) { $0.formUnion($1.categoryTokens) }
        guard !apps.isEmpty || !appleCategories.isEmpty else { return }

        let goal = store.goalMinutes
        func event(after minutes: Int) -> DeviceActivityEvent {
            DeviceActivityEvent(
                applications: apps,
                categories: appleCategories,
                threshold: DateComponents(hour: minutes / 60, minute: minutes % 60),
                includesPastActivity: true
            )
        }
        var events = [DeviceActivityEvent.Name.goalExceeded: event(after: goal)]
        if store.warnsNearLimit { events[.goalNear] = event(after: goal - warningMinutes) }
        let wholeDay = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true
        )
        try center.startMonitoring(.dailyGoal, during: wholeDay, events: events)

        var streak = store.streak
        streak.start(on: .now)
        store.streak = streak
    }
}
