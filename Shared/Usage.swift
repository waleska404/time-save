import Foundation
@preconcurrency import ManagedSettings

/// What Home needs to draw a day. Built only inside the report extension.
struct DayUsage: Sendable {
    struct CategoryTotal: Identifiable, Sendable {
        let category: UsageCategory
        var duration: TimeInterval
        var id: String { category.id }
    }

    struct AppTotal: Identifiable, Sendable {
        let id: String
        var token: ApplicationToken?
        var name: String
        var duration: TimeInterval
    }

    var hours = [TimeInterval](repeating: 0, count: 24)
    var categories: [CategoryTotal] = []
    var apps: [AppTotal] = []
    /// Average of the previous days that have data, or nil when there are none yet.
    var previousAverage: TimeInterval?
    var goal: TimeInterval = 0

    var total: TimeInterval { categories.reduce(0) { $0 + $1.duration } }
    var distracting: TimeInterval {
        categories.filter { $0.category.kind == .distracting }.reduce(0) { $0 + $1.duration }
    }
}

extension TimeInterval {
    var wholeMinutes: Int { Int(self) / 60 }

    /// "3 h 12 min", "2 h", "47 min", "< 1 min".
    var longDuration: String {
        if self > 0, wholeMinutes == 0 { return "< 1 min" }
        let (hours, minutes) = wholeMinutes.quotientAndRemainder(dividingBy: 60)
        if hours == 0 { return "\(minutes) min" }
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
    }

    /// "3 h 12", "1 h 08", "47 min".
    var shortDuration: String {
        let (hours, minutes) = wholeMinutes.quotientAndRemainder(dividingBy: 60)
        if hours == 0 { return "\(minutes) min" }
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(String(format: "%02d", minutes))"
    }
}

#if targetEnvironment(simulator)
extension DayUsage {
    /// The simulator has no Screen Time data, so the app draws this sample there.
    static let sample: DayUsage = {
        let minutes: [Double] = [0, 0, 0, 0, 0, 0, 0, 6, 14, 8, 5, 9, 12, 18, 16, 7, 6, 13, 17, 12, 15, 20, 14, 0]
        return DayUsage(
            hours: minutes.map { $0 * 60 },
            categories: zip(UsageCategory.defaults, [68.0, 47, 31, 24, 14, 8]).map { .init(category: $0, duration: $1 * 60) },
            apps: [("Instagram", 42.0), ("YouTube", 38), ("TikTok", 26)].map { .init(id: $0.0, token: nil, name: $0.0, duration: $0.1 * 60) },
            previousAverage: 220 * 60,
            goal: TimeInterval(Store.shared.goalMinutes * 60)
        )
    }()
}
#endif
