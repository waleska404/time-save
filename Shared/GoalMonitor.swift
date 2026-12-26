@preconcurrency import DeviceActivity
@preconcurrency import FamilyControls
import Foundation

extension DeviceActivityName {
    static let dailyGoal = Self("dailyGoal")
}

extension DeviceActivityEvent.Name {
    static let goalExceeded = Self("goalExceeded")
}

/// Asks the system to report when distracting apps go over the daily goal.
enum GoalMonitor {
    static func restart(store: Store = .shared) throws {
        let center = DeviceActivityCenter()
        center.stopMonitoring([.dailyGoal])

        let distracting = store.categories.filter { $0.kind == .distracting }.map(\.selection)
        let apps = distracting.reduce(into: Set()) { $0.formUnion($1.applicationTokens) }
        let appleCategories = distracting.reduce(into: Set()) { $0.formUnion($1.categoryTokens) }
        guard !apps.isEmpty || !appleCategories.isEmpty else { return }

        let goal = store.goalMinutes
        let event = DeviceActivityEvent(
            applications: apps,
            categories: appleCategories,
            threshold: DateComponents(hour: goal / 60, minute: goal % 60),
            includesPastActivity: true
        )
        let wholeDay = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true
        )
        try center.startMonitoring(.dailyGoal, during: wholeDay, events: [.goalExceeded: event])

        var streak = store.streak
        streak.start(on: .now)
        store.streak = streak
    }
}
