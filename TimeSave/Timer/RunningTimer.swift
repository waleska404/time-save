import Foundation

/// The session in progress. Only dates are stored, so it stays exact while the app
/// is closed or the phone restarts.
struct RunningTimer: Codable, Equatable, Sendable {
    var start: Date
    var projectID: UUID?
    private(set) var pausedDuration: TimeInterval = 0
    private(set) var pausedAt: Date?

    init(start: Date, projectID: UUID?) {
        self.start = start
        self.projectID = projectID
    }

    var isPaused: Bool { pausedAt != nil }

    func elapsed(at date: Date) -> TimeInterval {
        max((pausedAt ?? date).timeIntervalSince(start) - pausedDuration, 0)
    }

    mutating func pause(at date: Date) {
        guard pausedAt == nil else { return }
        pausedAt = date
    }

    mutating func resume(at date: Date) {
        guard let pausedAt else { return }
        pausedDuration += max(date.timeIntervalSince(pausedAt), 0)
        self.pausedAt = nil
    }

    /// Finishing while paused ends the session at the moment of the pause.
    func end(at date: Date) -> Date { max(pausedAt ?? date, start) }
}

/// The start and end a person enters by hand: one day and two times.
/// An end that is not after the start belongs to the next day.
struct ManualInterval: Equatable {
    var start: Date
    var end: Date
    var endsNextDay: Bool

    init(day: Date, from: Date, to: Date, calendar: Calendar = .current) {
        func moment(_ time: Date) -> Date {
            let parts = calendar.dateComponents([.hour, .minute], from: time)
            return calendar.date(bySettingHour: parts.hour ?? 0, minute: parts.minute ?? 0, second: 0, of: day) ?? day
        }
        start = moment(from)
        let sameDay = moment(to)
        endsNextDay = sameDay <= start
        end = endsNextDay ? calendar.date(byAdding: .day, value: 1, to: sameDay) ?? sameDay : sameDay
    }
}

/// Worked time in one calendar week. A session counts on the day it started.
struct WeekSummary {
    struct Day: Identifiable {
        let date: Date
        var duration: TimeInterval
        var id: Date { date }
    }

    let interval: DateInterval
    private(set) var days: [Day]

    var total: TimeInterval { days.reduce(0) { $0 + $1.duration } }

    init(containing date: Date, entries: [(start: Date, duration: TimeInterval)], calendar: Calendar = .current) {
        interval = calendar.dateInterval(of: .weekOfYear, for: date) ?? DateInterval(start: date, duration: 0)
        let first = interval.start
        days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: first) }.map { Day(date: $0, duration: 0) }
        for entry in entries where entry.start >= interval.start && entry.start < interval.end {
            if let index = days.firstIndex(where: { calendar.isDate($0.date, inSameDayAs: entry.start) }) {
                days[index].duration += entry.duration
            }
        }
    }
}

extension TimeInterval {
    /// "42:18" or "1:42:18".
    var clock: String {
        let seconds = Int(self)
        let (hours, rest) = seconds.quotientAndRemainder(dividingBy: 3600)
        let tail = String(format: "%02d:%02d", rest / 60, rest % 60)
        return hours > 0 ? "\(hours):\(tail)" : tail
    }
}

extension Store {
    var timer: RunningTimer? {
        get { read(.timer) }
        nonmutating set { write(newValue, .timer) }
    }
}
