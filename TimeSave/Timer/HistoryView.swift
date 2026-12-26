import Charts
import SwiftData
import SwiftUI

struct HistoryView: View {
    @Query(sort: \WorkSession.start, order: .reverse) private var sessions: [WorkSession]
    @State private var date = Date.now
    @State private var editing: WorkSession?
    @State private var isAdding = false

    private var week: WeekSummary {
        WeekSummary(containing: date, entries: sessions.map { ($0.start, $0.duration) })
    }

    var body: some View {
        let week = week
        let visible = sessions.filter { $0.start >= week.interval.start && $0.start < week.interval.end }
        ScrollView {
            VStack(spacing: 10) {
                summary(week)
                if visible.isEmpty {
                    Text("No sessions this week").foregroundStyle(Theme.secondary).padding(.vertical, 24)
                } else {
                    byProject(visible)
                    ForEach(byDay(visible), id: \.day) { group in
                        VStack(alignment: .leading, spacing: 0) {
                            Text(dayTitle(group.day)).sectionLabel()
                            ForEach(group.sessions) { session in
                                if session.id != group.sessions.first?.id { Theme.track.frame(height: 1) }
                                SessionRow(session: session) { editing = session }
                            }
                        }
                        .card()
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Add session", systemImage: "plus") { isAdding = true }
        }
        .sheet(item: $editing) { SessionEditor(session: $0) }
        .sheet(isPresented: $isAdding) { SessionEditor(session: nil) }
    }

    private func summary(_ week: WeekSummary) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text(week.total.longDuration).font(.largeTitle.weight(.heavy))
                    Text(weekTitle(week)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.secondary)
                }
                Spacer()
                step("chevron.left", "Previous week", by: -1)
                step("chevron.right", "Next week", by: 1).disabled(week.interval.contains(.now))
            }
            Chart(week.days) { day in
                BarMark(
                    x: .value("Day", day.date, unit: .day),
                    y: .value("Hours", day.duration / 3600),
                    width: 22
                )
                .foregroundStyle(Theme.accent)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6))
                .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide)))
                .accessibilityValue(day.duration.longDuration)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                }
            }
            .chartYAxis(.hidden)
            .chartYScale(domain: 0...max((week.days.map(\.duration).max() ?? 0) / 3600, 0.01))
            .frame(height: 130)
        }
        .card()
    }

    private func step(_ icon: String, _ label: LocalizedStringKey, by weeks: Int) -> some View {
        Button {
            date = Calendar.current.date(byAdding: .weekOfYear, value: weeks, to: date) ?? date
        } label: {
            Image(systemName: icon).fontWeight(.semibold)
                .frame(width: 44, height: 44)
                .background(Theme.track, in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func byProject(_ sessions: [WorkSession]) -> some View {
        let totals = Dictionary(grouping: sessions, by: { $0.project?.id })
            .map { (name: $1[0].projectName, id: $0?.uuidString ?? "", duration: $1.reduce(0) { $0 + $1.duration }) }
            .sorted { $0.duration > $1.duration }
        return VStack(alignment: .leading, spacing: 0) {
            Text("By project").sectionLabel()
            ForEach(totals, id: \.id) { item in
                if item.id != totals.first?.id { Theme.track.frame(height: 1) }
                HStack {
                    Text(item.name).fontWeight(.semibold).lineLimit(1)
                    Spacer()
                    Text(item.duration.longDuration).font(.subheadline).foregroundStyle(Theme.secondary)
                }
                .frame(minHeight: 42)
                .accessibilityElement(children: .combine)
            }
        }
        .card()
    }

    private func byDay(_ sessions: [WorkSession]) -> [(day: Date, sessions: [WorkSession])] {
        Dictionary(grouping: sessions) { Calendar.current.startOfDay(for: $0.start) }
            .map { (day: $0, sessions: $1) }
            .sorted { $0.day > $1.day }
    }

    private func dayTitle(_ day: Date) -> String {
        if Calendar.current.isDateInToday(day) { return String(localized: "Today") }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide)).capitalizedFirst
    }

    private func weekTitle(_ week: WeekSummary) -> String {
        if week.interval.contains(.now) { return String(localized: "Work this week") }
        return (week.interval.start..<week.interval.end.addingTimeInterval(-1)).formatted(.interval.day().month())
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).localizedUppercase + dropFirst() }
}
