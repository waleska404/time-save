import DeviceActivity
import ExtensionKit
import ManagedSettings
import SwiftUI

@main
struct UsageReportExtension: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        DayReport { DayView(usage: $0) }
        GoalReport { GoalView(usage: $0) }
        RemainingReport { RemainingView(usage: $0) }
        TopAppsReport { TopAppsView(apps: $0.apps) }
    }
}

struct DayReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .day
    let content: (DayUsage) -> DayView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> DayUsage {
        await UsageReader.today(from: data)
    }
}

struct GoalReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .goal
    let content: (DayUsage) -> GoalView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> DayUsage {
        await UsageReader.today(from: data)
    }
}

struct RemainingReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .remaining
    let content: (DayUsage) -> RemainingView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> DayUsage {
        await UsageReader.today(from: data)
    }
}

struct TopAppsReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .topApps
    let content: (DayUsage) -> TopAppsView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> DayUsage {
        await UsageReader.today(from: data)
    }
}

enum UsageReader {
    /// Reads hourly segments covering today and, when requested, the days before it.
    static func today(from data: DeviceActivityResults<DeviceActivityData>) async -> DayUsage {
        let store = Store.shared
        let categories = store.categories
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        var hours = [TimeInterval](repeating: 0, count: 24)
        var byCategory: [String: TimeInterval] = [:]
        var byApp: [String: DayUsage.AppTotal] = [:]
        var previousDays: [Date: TimeInterval] = [:]

        for await device in data {
            for await segment in device.activitySegments {
                let start = segment.dateInterval.start
                let day = calendar.startOfDay(for: start)
                for await group in segment.categories {
                    for await activity in group.applications {
                        let app = activity.application
                        guard let owner = categories.owner(of: app.token, in: group.category.token),
                              owner.countsInTotal else { continue }
                        let duration = activity.totalActivityDuration
                        guard day == today else {
                            previousDays[day, default: 0] += duration
                            continue
                        }
                        hours[calendar.component(.hour, from: start)] += duration
                        byCategory[owner.id, default: 0] += duration
                        let id = app.bundleIdentifier ?? app.localizedDisplayName ?? "unknown"
                        byApp[id, default: .init(id: id, token: app.token, name: app.localizedDisplayName ?? id, duration: 0)].duration += duration
                    }
                }
            }
        }

        return DayUsage(
            hours: hours,
            categories: categories.filter(\.countsInTotal).map { .init(category: $0, duration: byCategory[$0.id] ?? 0) },
            apps: Array(byApp.values.sorted { $0.duration > $1.duration }.prefix(3)),
            previousAverage: previousDays.isEmpty ? nil : previousDays.values.reduce(0, +) / Double(previousDays.count),
            goal: TimeInterval(store.goalMinutes * 60)
        )
    }
}
