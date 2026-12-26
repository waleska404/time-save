import SwiftData
import SwiftUI

/// Adds a session by hand, or corrects an existing one.
struct SessionEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var projects: [Project]

    private let session: WorkSession?
    @State private var project: String
    @State private var day: Date
    @State private var from: Date
    @State private var to: Date
    @State private var note: String
    @State private var isDeleting = false

    init(session: WorkSession?) {
        self.session = session
        let end = session?.end ?? .now
        let start = session?.start ?? max(end.addingTimeInterval(-3600), Calendar.current.startOfDay(for: end))
        _project = State(initialValue: session?.project?.id.uuidString ?? "")
        _day = State(initialValue: start)
        _from = State(initialValue: start)
        _to = State(initialValue: end)
        _note = State(initialValue: session?.note ?? "")
    }

    /// Untouched times keep their exact seconds; edited ones are rounded to the minute.
    private var interval: ManualInterval {
        var result = ManualInterval(day: day, from: from, to: to)
        if let session, day == session.start, from == session.start, to == session.end {
            result.start = session.start
            result.end = session.end
        }
        return result
    }

    private var paused: TimeInterval { session?.pausedDuration ?? 0 }
    private var duration: TimeInterval { max(interval.end.timeIntervalSince(interval.start) - paused, 0) }

    private var problem: LocalizedStringKey? {
        if interval.end > .now.addingTimeInterval(60) { return "A session cannot end in the future." }
        if duration <= 0 { return "The session is shorter than its pauses." }
        return nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Project").sectionLabel()
                        ProjectPicker(selection: $project)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()

                    VStack(spacing: 10) {
                        DatePicker("Day", selection: $day, in: ...Date.now, displayedComponents: .date)
                        DatePicker("From", selection: $from, displayedComponents: .hourAndMinute)
                        DatePicker("To", selection: $to, displayedComponents: .hourAndMinute)
                    }
                    .fontWeight(.semibold)
                    .card()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Note (optional)").sectionLabel()
                        TextField("What did you work on?", text: $note, axis: .vertical)
                            .padding(14)
                            .background(Theme.track, in: .rect(cornerRadius: 16))
                    }
                    .card()

                    durationCard

                    if session != nil {
                        Button("Delete session", role: .destructive) { isDeleting = true }
                            .fontWeight(.bold)
                            .foregroundStyle(.red)
                            .frame(minHeight: 48)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .safeAreaInset(edge: .bottom) {
                Button("Save", action: save)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(problem != nil)
                    .opacity(problem == nil ? 1 : 0.5)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
            .navigationTitle(session == nil ? "Add session" : "Edit session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .confirmationDialog("Delete this session?", isPresented: $isDeleting, titleVisibility: .visible) {
                Button("Delete session", role: .destructive, action: delete)
            }
        }
        .fontDesign(.rounded)
        .tint(Theme.accentText)
    }

    private var durationCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Duration").fontWeight(.semibold)
                Spacer()
                Text(duration.longDuration).font(.title3.weight(.heavy))
            }
            Group {
                if let problem {
                    Text(problem).foregroundStyle(.red)
                } else {
                    if interval.endsNextDay { Text("Ends the next day") }
                    if paused >= 60 { Text("Without \(paused.longDuration) of pauses") }
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.secondary)
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    private func save() {
        let target = session ?? WorkSession(start: .now, end: .now)
        target.start = interval.start
        target.end = interval.end
        target.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if session == nil { context.insert(target) }
        target.project = projects.first { $0.id.uuidString == project }
        try? context.save()
        dismiss()
    }

    private func delete() {
        guard let session else { return }
        dismiss()
        context.delete(session)
        try? context.save()
    }
}
