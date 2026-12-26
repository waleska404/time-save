import Foundation

/// Settings shared between the app and its extensions through the App Group.
struct Store: @unchecked Sendable {
    static let appGroup = "group.com.waleska404.timesave"
    static let shared = Store()

    private let defaults = UserDefaults(suiteName: appGroup) ?? .standard

    private enum Key: String {
        case hasOnboarded, goalMinutes, categories, streak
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

    private func read<Value: Decodable>(_ key: Key) -> Value? {
        defaults.data(forKey: key.rawValue).flatMap { try? JSONDecoder().decode(Value.self, from: $0) }
    }

    private func write(_ value: some Encodable, _ key: Key) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key.rawValue)
    }
}
