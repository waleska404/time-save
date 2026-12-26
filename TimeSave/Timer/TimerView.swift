import SwiftData
import SwiftUI

struct TimerView: View {
    enum Route: Hashable { case history }

    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query(sort: \Project.createdAt) private var projects: [Project]
    @Query(sort: \WorkSession.start, order: .reverse) private var sessions: [WorkSession]
    @AppStorage("selectedProject") private var selectedProject = ""

    @State private var path: [Route] = []
    @State private var isSessionShown = false
    @State private var isAdding = false
    @State private var editing: WorkSession?

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 10) {
                    header
                    startCard
                    totals
                    if !sessions.isEmpty { recent }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { _ in HistoryView() }
        }
        .sheet(isPresented: $isAdding) { SessionEditor(session: nil) }
        .sheet(item: $editing) { SessionEditor(session: $0) }
        .fullScreenCover(isPresented: $isSessionShown) {
            ActiveSessionView(projectName: runningProjectName, finish: finish)
        }
    }

    private var header: some View {
        HStack {
            Text("Timer").font(.title.weight(.heavy)).accessibilityAddTraits(.isHeader)
            Spacer()
            Button { isAdding = true } label: { RoundIcon(name: "plus") }.accessibilityLabel("Add session")
        }
        .padding(.leading, 6)
    }

    private var startCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            if model.timer == nil {
                Text("Project").sectionLabel()
                ProjectPicker(selection: $selectedProject)
            }
            Button {
                if model.timer == nil { model.startTimer(projectID: UUID(uuidString: selectedProject)) }
                isSessionShown = true
            } label: {
                startLabel
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 26)
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private var startLabel: some View {
        VStack(spacing: 6) {
            if let timer = model.timer {
                TimelineView(.periodic(from: timer.start, by: 1)) { timeline in
                    Text(timer.elapsed(at: timeline.date).clock).font(.title.weight(.heavy)).monospacedDigit()
                }
                Text(timer.isPaused ? "Paused" : "In progress").font(.subheadline.weight(.semibold))
            } else {
                Image(systemName: "play").font(.largeTitle.weight(.semibold))
                Text("Start").font(.title2.weight(.heavy))
            }
        }
        .foregroundStyle(.white)
        .frame(width: 184, height: 184)
        .background(Theme.accent, in: .circle)
        .padding(14)
        .background(Theme.track, in: .circle)
        .contentShape(.circle)
        .accessibilityElement(children: .combine)
    }

    private var totals: some View {
        let week = WeekSummary(containing: .now, entries: sessions.map { ($0.start, $0.duration) })
        let today = week.days.first { Calendar.current.isDateInToday($0.date) }?.duration ?? 0
        return HStack(spacing: 10) {
            total("Today", today)
            total("This week", week.total)
        }
    }

    private func total(_ title: LocalizedStringKey, _ duration: TimeInterval) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).sectionLabel()
            Text(duration.longDuration).font(.title3.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .combine)
    }

    private var recent: some View {
        VStack(spacing: 0) {
            NavigationLink(value: Route.history) {
                HStack {
                    Text("Latest sessions").fontWeight(.semibold)
                    Spacer()
                    Text("See all").fontWeight(.bold).foregroundStyle(Theme.accentText)
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                }
                .frame(minHeight: 46)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            ForEach(sessions.prefix(3)) { session in
                Theme.track.frame(height: 1)
                SessionRow(session: session, showsDay: true) { editing = session }
            }
        }
        .padding(.vertical, -10)
        .card()
    }

    private var runningProjectName: String {
        projects.first { $0.id == model.timer?.projectID }?.name ?? String(localized: "No project")
    }

    private func finish(saving: Bool) {
        guard let timer = model.stopTimer() else { return }
        isSessionShown = false
        guard saving else { return }
        let end = timer.end(at: .now)
        let worked = timer.elapsed(at: end)
        context.insert(WorkSession(
            start: timer.start,
            end: end,
            pausedDuration: max(end.timeIntervalSince(timer.start) - worked, 0),
            project: projects.first { $0.id == timer.projectID }
        ))
        try? context.save()
        path = [.history]
    }
}

struct SessionRow: View {
    var session: WorkSession
    var showsDay = false
    var edit: () -> Void

    var body: some View {
        Button(action: edit) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(session.projectName).fontWeight(.semibold).lineLimit(1)
                    Text(detail).font(.footnote).foregroundStyle(Theme.secondary)
                }
                Spacer()
                Text(session.duration.longDuration).font(.subheadline).foregroundStyle(Theme.secondary)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
            }
            .frame(minHeight: 54)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Edit session")
    }

    private var detail: String {
        guard showsDay, !Calendar.current.isDateInToday(session.start) else { return session.timeRange }
        return "\(session.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))), \(session.timeRange)"
    }
}

struct RoundIcon: View {
    var name: String

    var body: some View {
        Image(systemName: name)
            .font(.body.weight(.semibold))
            .foregroundStyle(Theme.ink)
            .frame(width: 44, height: 44)
            .background(Theme.card, in: .circle)
    }
}

extension View {
    func sectionLabel() -> some View {
        font(.footnote.weight(.bold)).foregroundStyle(Theme.secondary)
    }
}
