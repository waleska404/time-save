import FamilyControls
import Foundation
import Observation

@MainActor @Observable
final class AppModel {
    private let store = Store.shared

    private(set) var hasOnboarded: Bool
    private(set) var streak = StreakLog.Summary()
    private(set) var timer: RunningTimer? {
        didSet { store.timer = timer }
    }
    var setupError: String?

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
        refresh()
    }

    func refresh() {
        streak = store.streak.summary(today: .now)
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
        do {
            try GoalMonitor.restart()
        } catch {
            #if !targetEnvironment(simulator)
            setupError = String(localized: "The daily goal could not be started. Try again from Settings.")
            #endif
        }
    }
}
