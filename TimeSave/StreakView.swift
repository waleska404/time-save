import DeviceActivity
import SwiftUI

struct StreakView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                summary
                today
                HStack(spacing: 10) {
                    tile("Best streak", Text("\(model.streak.best) days"), detail: bestMonth)
                    let month = model.streakLog.month(containing: .now)
                    tile("This month", Text("\(month.met) of \(month.finished)"), detail: Text("days within your limits"))
                }
                Text("A day counts if you stay within your goal and every daily limit. If you go over, the streak goes back to zero, but your best one stays.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(6)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Streak")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var summary: some View {
        VStack(spacing: 20) {
            VStack(spacing: 2) {
                Image(systemName: "flame")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(Theme.accentText)
                    .frame(width: 84, height: 84)
                    .background(Theme.track, in: .circle)
                    .padding(.bottom, 8)
                    .accessibilityHidden(true)
                Text("\(model.streak.current) days")
                    .font(.system(size: 52, weight: .heavy, design: .rounded))
                    .minimumScaleFactor(0.6)
                Text("within your limits").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.secondary)
            }
            .accessibilityElement(children: .combine)
            HStack {
                ForEach(week, id: \.self) { day in
                    StreakDay(date: day, state: model.streakLog.state(of: day, today: .now)).frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
        .card()
    }

    private var today: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(todayMessage).font(.headline.weight(.heavy))
            if model.streakLog.firstDay != nil {
                ReportView(context: .remaining).frame(height: RemainingView.height)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var todayMessage: LocalizedStringKey {
        switch model.streakLog.state(of: .now, today: .now) {
        case .missed: "You went over today. You can start again tomorrow."
        case .untracked where model.streakLog.firstDay == nil: "Choose your distracting apps in Settings to start your streak"
        case .untracked: "Your first day starts tomorrow"
        default: "Today can be day \(model.streak.current + 1)"
        }
    }

    private var bestMonth: Text {
        guard let date = model.streak.bestEnd else { return Text(verbatim: " ") }
        return Text(date, format: .dateTime.month(.wide).year())
    }

    private var week: [Date] {
        let calendar = Calendar.current
        guard let start = calendar.dateInterval(of: .weekOfYear, for: .now)?.start else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private func tile(_ title: LocalizedStringKey, _ value: Text, detail: Text) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).sectionLabel()
            value.font(.title3.weight(.heavy))
            detail.font(.caption).foregroundStyle(Theme.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .combine)
    }
}

private struct StreakDay: View {
    var date: Date
    var state: StreakLog.DayState

    private var isToday: Bool { Calendar.current.isDateInToday(date) }

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon ?? "circle")
                .font(.body.weight(.bold))
                .foregroundStyle(state == .met ? .white : (state == .inPlay ? Theme.accentText : Theme.secondary))
                .opacity(icon == nil ? 0 : 1)
                .frame(width: 38, height: 38)
                .background(state == .met ? Theme.accent : (state == .inPlay ? .clear : Theme.track), in: .circle)
                .overlay { if state == .inPlay { Circle().strokeBorder(Theme.accentText, lineWidth: 3) } }
            Text(date, format: .dateTime.weekday(.narrow))
                .font(.footnote.weight(isToday ? .heavy : .semibold))
                .foregroundStyle(isToday ? Theme.ink : Theme.secondary)
        }
        .accessibilityElement()
        .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide)))
        .accessibilityValue(Text(stateName))
    }

    private var icon: String? {
        switch state {
        case .met: "checkmark"
        case .missed: "xmark"
        case .inPlay: "flame"
        case .upcoming, .untracked: nil
        }
    }

    private var stateName: LocalizedStringKey {
        switch state {
        case .met: "Within your limits"
        case .missed: "Over your limits"
        case .inPlay: "In progress"
        case .upcoming: "Upcoming"
        case .untracked: "Not measured"
        }
    }
}
