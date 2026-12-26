import Foundation
import SwiftData

@Model
final class Project {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date
    @Relationship(deleteRule: .nullify, inverse: \WorkSession.project) var sessions: [WorkSession] = []

    init(name: String) {
        id = UUID()
        self.name = name
        createdAt = .now
    }
}

@Model
final class WorkSession {
    var start: Date
    var end: Date
    var pausedDuration: TimeInterval
    var note: String
    var project: Project?

    init(start: Date, end: Date, pausedDuration: TimeInterval = 0, note: String = "", project: Project? = nil) {
        self.start = start
        self.end = end
        self.pausedDuration = pausedDuration
        self.note = note
        self.project = project
    }

    var duration: TimeInterval { max(end.timeIntervalSince(start) - pausedDuration, 0) }

    var projectName: String { project?.name ?? String(localized: "No project") }

    var timeRange: String {
        let style = Date.FormatStyle(date: .omitted, time: .shortened)
        return String(localized: "\(start.formatted(style)) to \(end.formatted(style))")
    }
}
