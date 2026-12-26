import FamilyControls
import Foundation
import Observation

@MainActor @Observable
final class AppModel {
    private let store = Store.shared

    private(set) var hasOnboarded: Bool
    private(set) var streak = StreakLog.Summary()
    private(set) var streakLog = StreakLog()
    private(set) var timer: RunningTimer? {
        didSet { store.timer = timer }
    }
    /// Changes when the goal or the categories do, so the reports are drawn again.
    private(set) var reportVersion = 0
    var setupError: String?

    var appearance: Appearance {
        didSet { store.appearance = appearance }
    }

    var warnsNearLimit: Bool {
        didSet {
            store.warnsNearLimit = warnsNearLimit
            restartGoal()
        }
    }

    var sendsDailySummary: Bool {
        didSet {
            store.sendsDailySummary = sendsDailySummary
            Reminders.setDailySummary(sendsDailySummary)
        }
    }

    var goalMinutes: Int {
        didSet { store.goalMinutes = goalMinutes }
    }

    var categories: [UsageCategory] {
        didSet { store.categories = categories }
    }

    init() {
        hasOnboarded = store.hasOnboarded
        goalMinutes = store.goalMinutes
        categories = store.categories
        timer = store.timer
        appearance = store.appearance
        warnsNearLimit = store.warnsNearLimit
        sendsDailySummary = store.sendsDailySummary
        refresh()
    }

    func refresh() {
        streakLog = store.streak
        streak = streakLog.summary(today: .now)
    }

    /// Returns true when the person can continue with the setup.
    func requestAccess() async -> Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            return true
        } catch {
            setupError = String(localized: "Screen Time access is needed to measure your day. You can allow it and try again.")
            return false
        }
        #endif
    }

    func assign(_ selection: FamilyActivitySelection, to category: UsageCategory) {
        categories.assign(selection, to: category.id)
    }

    func saveGoal(_ minutes: Int) {
        goalMinutes = minutes
        restartGoal()
    }

    func save(_ category: UsageCategory) {
        var updated = categories
        if let index = updated.firstIndex(where: { $0.id == category.id }) {
            updated[index] = category
        } else {
            updated.insert(category, at: updated.firstIndex(where: \.isOther) ?? updated.endIndex)
        }
        updated.assign(category.selection, to: category.id)
        categories = updated
        restartGoal()
    }

    func delete(_ category: UsageCategory) {
        categories.removeAll { $0.id == category.id && !$0.isOther }
        restartGoal()
    }

    /// Goes back to a fresh install. Work sessions are deleted by the caller.
    func eraseAll() {
        GoalMonitor.stop()
        Reminders.setDailySummary(false)
        store.eraseAll()
        UserDefaults.standard.removeObject(forKey: "selectedProject")

        let fresh = AppModel()
        timer = nil
        appearance = fresh.appearance
        categories = fresh.categories
        goalMinutes = fresh.goalMinutes
        warnsNearLimit = false
        sendsDailySummary = false
        store.eraseAll()
        refresh()
        hasOnboarded = false
    }

    func startTimer(projectID: UUID?) {
        guard timer == nil else { return }
        timer = RunningTimer(start: .now, projectID: projectID)
    }

    func togglePause() {
        if timer?.isPaused == true { timer?.resume(at: .now) } else { timer?.pause(at: .now) }
    }

    func stopTimer() -> RunningTimer? {
        defer { timer = nil }
        return timer
    }

    func finishOnboarding() {
        restartGoal()
        store.hasOnboarded = true
        hasOnboarded = true
    }

    func restartGoal() {
        reportVersion += 1
        do {
            try GoalMonitor.restart()
        } catch {
            #if !targetEnvironment(simulator)
            setupError = String(localized: "The daily goal could not be started. Try again from Settings.")
            #endif
        }
        refresh()
    }
}
