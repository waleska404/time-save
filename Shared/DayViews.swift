@preconcurrency import DeviceActivity
@preconcurrency import FamilyControls
import SwiftUI

extension DeviceActivityReport.Context {
    static let day = Self("day")
    static let goal = Self("goal")
    static let topApps = Self("topApps")
    static let remaining = Self("remaining")
}

/// The day as a 24-hour clock: one bar per hour, longer the more the phone was used.
struct DayDial: View {
    var hours: [TimeInterval]

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let unit = min(size.width, size.height) / 256
            let peak = max(hours.max() ?? 0, 1)
            let stroke = StrokeStyle(lineWidth: 11 * unit, lineCap: .round)

            for (hour, seconds) in hours.enumerated() {
                let angle = (Double(hour) * 15 - 82.5) * .pi / 180
                func point(_ radius: Double) -> CGPoint {
                    CGPoint(x: center.x + cos(angle) * radius * unit, y: center.y + sin(angle) * radius * unit)
                }
                func bar(to radius: Double) -> Path {
                    Path { $0.move(to: point(80)); $0.addLine(to: point(radius)) }
                }
                context.stroke(bar(to: 112), with: .color(Theme.track), style: stroke)
                if seconds > 0 {
                    context.stroke(bar(to: 80 + 32 * seconds / peak), with: .color(Theme.accent), style: stroke)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct DayView: View {
    static let height: CGFloat = 430
    var usage: DayUsage

    var body: some View {
        VStack(spacing: 10) {
            dial
            CategoryBreakdown(totals: usage.categories).card()
        }
        .fontDesign(.rounded)
        .foregroundStyle(Theme.ink)
    }

    private var dial: some View {
        ZStack {
            DayDial(hours: usage.hours).frame(width: 256)
            VStack(spacing: 0) {
                Text(usage.total.shortDuration)
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                if let comparison {
                    Text(comparison)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(width: 128)
            .minimumScaleFactor(0.7)
            hourLabels
        }
        .frame(maxWidth: .infinity)
        .frame(height: 304)
        .card(padding: 0)
        .accessibilityElement(children: .combine)
    }

    private var hourLabels: some View {
        ZStack {
            Text(verbatim: "0 h").frame(maxHeight: .infinity, alignment: .top)
            Text(verbatim: "6 h").frame(maxWidth: .infinity, alignment: .trailing)
            Text(verbatim: "12 h").frame(maxHeight: .infinity, alignment: .bottom)
            Text(verbatim: "18 h").frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(Theme.secondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .accessibilityHidden(true)
    }

    private var comparison: LocalizedStringKey? {
        guard let average = usage.previousAverage else { return nil }
        let difference = usage.total - average
        if abs(difference) < 60 { return "Same as your average" }
        let amount = abs(difference).longDuration
        return difference < 0 ? "\(amount) less than your average" : "\(amount) more than your average"
    }
}

struct CategoryBreakdown: View {
    var totals: [DayUsage.CategoryTotal]

    private var visible: [DayUsage.CategoryTotal] { totals.filter { $0.duration >= 60 } }

    /// There is room for six: the most used ones, in their usual order.
    private var listed: [DayUsage.CategoryTotal] {
        let top = Set(totals.sorted { $0.duration > $1.duration }.prefix(6).map(\.id))
        return totals.filter { top.contains($0.id) }
    }

    var body: some View {
        VStack(spacing: 12) {
            GeometryReader { proxy in
                let gaps = CGFloat(max(visible.count - 1, 0)) * 2
                let sum = max(visible.reduce(0) { $0 + $1.duration }, 1)
                HStack(spacing: 2) {
                    ForEach(visible) { item in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Theme.category(item.category.colorIndex))
                            .frame(width: (proxy.size.width - gaps) * item.duration / sum)
                    }
                }
            }
            .frame(height: 12)
            .background(visible.isEmpty ? Theme.track : .clear, in: .rect(cornerRadius: 4))
            .accessibilityHidden(true)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible())], spacing: 6) {
                ForEach(listed) { item in
                    HStack(spacing: 6) {
                        Circle().fill(Theme.category(item.category.colorIndex)).frame(width: 9, height: 9)
                        Text(item.category.name).fontWeight(.semibold)
                        Spacer(minLength: 2)
                        Text(item.duration.shortDuration).foregroundStyle(Theme.secondary)
                    }
                    .font(.footnote)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

struct GoalView: View {
    static let height: CGFloat = 98
    var usage: DayUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Distraction").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(usage.distracting.shortDuration).font(.headline.weight(.heavy))
                Text("of \(usage.goal.shortDuration)").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            ProgressLine(fraction: usage.goal > 0 ? usage.distracting / usage.goal : 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .card()
        .fontDesign(.rounded)
        .foregroundStyle(Theme.ink)
        .accessibilityElement(children: .combine)
    }
}

/// The goal with the time left, for the Streak screen.
struct RemainingView: View {
    static let height: CGFloat = 40
    var usage: DayUsage

    var body: some View {
        VStack(spacing: 7) {
            HStack {
                Text("Distraction").fontWeight(.semibold)
                Spacer()
                Text(detail).foregroundStyle(Theme.secondary)
            }
            .font(.subheadline)
            .lineLimit(1)
            ProgressLine(fraction: usage.goal > 0 ? usage.distracting / usage.goal : 0)
        }
        .frame(maxHeight: .infinity)
        .background(Theme.card)
        .fontDesign(.rounded)
        .foregroundStyle(Theme.ink)
        .accessibilityElement(children: .combine)
    }

    private var detail: LocalizedStringKey {
        let left = usage.goal - usage.distracting
        return left > 0 ? "\(left.longDuration) left" : "\((-left).longDuration) over"
    }
}

struct TopAppsView: View {
    static let height: CGFloat = 72
    var apps: [DayUsage.AppTotal]

    var body: some View {
        HStack(spacing: 8) {
            if apps.isEmpty {
                Text("Your most used apps will show up here").font(.footnote).foregroundStyle(Theme.secondary)
            }
            ForEach(apps.prefix(3)) { app in
                HStack(spacing: 8) {
                    icon(for: app).frame(width: 32, height: 32)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(app.name).fontWeight(.bold)
                        Text(app.duration.shortDuration).foregroundStyle(Theme.secondary)
                    }
                    .font(.caption)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .card(padding: 14)
        .fontDesign(.rounded)
        .foregroundStyle(Theme.ink)
    }

    @ViewBuilder
    private func icon(for app: DayUsage.AppTotal) -> some View {
        if let token = app.token {
            Label(token).labelStyle(.iconOnly)
        } else {
            Text(app.name.prefix(1))
                .font(.footnote.weight(.heavy))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.track, in: .rect(cornerRadius: 10))
        }
    }
}
