import Foundation

/// Settings shared between the app and its extensions through the App Group.
struct Store: @unchecked Sendable {
    static let appGroup = "group.com.waleska404.timesave"
    static let shared = Store()

    private let defaults = UserDefaults(suiteName: appGroup) ?? .standard

    enum Key: String, CaseIterable {
        case hasOnboarded, goalMinutes, categories, streak, timer
        case appearance, warnsNearLimit, sendsDailySummary, lastWarningDay
    }

    var hasOnboarded: Bool {
        get { defaults.bool(forKey: Key.hasOnboarded.rawValue) }
        nonmutating set { defaults.set(newValue, forKey: Key.hasOnboarded.rawValue) }
    }

    var goalMinutes: Int {
        get { defaults.object(forKey: Key.goalMinutes.rawValue) as? Int ?? 120 }
        nonmutating set { defaults.set(newValue, forKey: Key.goalMinutes.rawValue) }
    }

    var categories: [UsageCategory] {
        get { read(.categories) ?? UsageCategory.defaults }
        nonmutating set { write(newValue, .categories) }
    }

    var streak: StreakLog {
        get { read(.streak) ?? StreakLog() }
        nonmutating set { write(newValue, .streak) }
    }

    var warnsNearLimit: Bool {
        get { defaults.bool(forKey: Key.warnsNearLimit.rawValue) }
        nonmutating set { defaults.set(newValue, forKey: Key.warnsNearLimit.rawValue) }
    }

    var sendsDailySummary: Bool {
        get { defaults.bool(forKey: Key.sendsDailySummary.rawValue) }
        nonmutating set { defaults.set(newValue, forKey: Key.sendsDailySummary.rawValue) }
    }

    /// The last day the person was warned, so changing the goal never repeats the warning.
    var lastWarningDay: String? {
        get { string(.lastWarningDay) }
        nonmutating set { set(newValue, .lastWarningDay) }
    }

    func eraseAll() {
        Key.allCases.forEach { defaults.removeObject(forKey: $0.rawValue) }
    }

    func string(_ key: Key) -> String? { defaults.string(forKey: key.rawValue) }

    func set(_ value: String?, _ key: Key) { defaults.set(value, forKey: key.rawValue) }

    func read<Value: Decodable>(_ key: Key) -> Value? {
        defaults.data(forKey: key.rawValue).flatMap { try? JSONDecoder().decode(Value.self, from: $0) }
    }

    func write(_ value: some Encodable, _ key: Key) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key.rawValue)
    }
}
