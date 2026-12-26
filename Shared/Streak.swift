import Foundation

/// Days on which a limit was exceeded. A day counts towards the streak once it has
/// finished without exceeding the daily goal or any daily limit.
struct StreakLog: Codable, Equatable, Sendable {
    var firstDay: String?
    var exceededDays: Set<String> = []

    struct Summary: Equatable, Sendable {
        var current = 0
        var best = 0
        /// The last day of the best streak.
        var bestEnd: Date?
        var isTodayExceeded = false
    }

    enum DayState: Sendable {
        case met, missed, inPlay, upcoming, untracked
    }

    func state(of date: Date, today: Date, calendar: Calendar = .current) -> DayState {
        let key = Self.key(for: date, calendar: calendar)
        let todayKey = Self.key(for: today, calendar: calendar)
        if key > todayKey { return .upcoming }
        if exceededDays.contains(key) { return .missed }
        guard let firstDay, key >= firstDay else { return .untracked }
        return key == todayKey ? .inPlay : .met
    }

    /// Finished days of the month that were measured, and how many stayed within the limits.
    func month(containing today: Date, calendar: Calendar = .current) -> (met: Int, finished: Int) {
        guard let start = calendar.dateInterval(of: .month, for: today)?.start else { return (0, 0) }
        let states = (0..<(calendar.component(.day, from: today) - 1))
            .compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
            .map { state(of: $0, today: today, calendar: calendar) }
        let met = states.count { $0 == .met }
        return (met, met + states.count { $0 == .missed })
    }

    static func key(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Tracking starts on the first full day, so a half-measured day never counts.
    mutating func start(on date: Date, calendar: Calendar = .current) {
        guard firstDay == nil, let next = calendar.date(byAdding: .day, value: 1, to: date) else { return }
        firstDay = Self.key(for: next, calendar: calendar)
    }

    mutating func markExceeded(on date: Date, calendar: Calendar = .current) {
        exceededDays.insert(Self.key(for: date, calendar: calendar))
    }

    func summary(today: Date, calendar: Calendar = .current) -> Summary {
        let todayKey = Self.key(for: today, calendar: calendar)
        var result = Summary(isTodayExceeded: exceededDays.contains(todayKey))
        guard let firstDay else { return result }

        var run = 0
        var runEnd: Date?
        var isCurrentRun = true
        var day = today
        while let previous = calendar.date(byAdding: .day, value: -1, to: day) {
            day = previous
            let key = Self.key(for: day, calendar: calendar)
            guard key >= firstDay else { break }
            if exceededDays.contains(key) {
                if isCurrentRun { result.current = run }
                isCurrentRun = false
                run = 0
                runEnd = nil
            } else {
                run += 1
                if runEnd == nil { runEnd = day }
                if run > result.best {
                    result.best = run
                    result.bestEnd = runEnd
                }
            }
        }
        if isCurrentRun { result.current = run }
        if result.isTodayExceeded { result.current = 0 }
        return result
    }
}
