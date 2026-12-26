import DeviceActivity
import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var isBlockInfoShown = false

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                header
                report(.day, days: 8, height: DayView.height)
                HStack(spacing: 10) {
                    report(.goal, days: 1, height: GoalView.height)
                    blockButton
                }
                report(.topApps, days: 1, height: TopAppsView.height)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .onChange(of: scenePhase) { if scenePhase == .active { model.refresh() } }
        .alert("This section is not ready yet", isPresented: $isBlockInfoShown) { Button("OK") {} }
    }

    private var header: some View {
        HStack {
            Text("Today").font(.title.weight(.heavy)).accessibilityAddTraits(.isHeader)
            Spacer()
            Label("\(model.streak.current) days", systemImage: "flame")
                .font(.headline.weight(.heavy))
                .labelStyle(StreakLabelStyle())
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(Theme.card, in: .capsule)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Streak: \(model.streak.current) days")
        }
        .padding(.leading, 6)
        .frame(minHeight: 44)
    }

    private var blockButton: some View {
        Button { isBlockInfoShown = true } label: {
            HStack(alignment: .bottom) {
                Text("Block now").font(.headline.weight(.heavy)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "lock").font(.title2.weight(.semibold))
            }
            .foregroundStyle(.white)
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .background(Theme.accent, in: .rect(cornerRadius: 26, style: .continuous))
        }
        .frame(height: GoalView.height)
    }

    @ViewBuilder
    private func report(_ context: DeviceActivityReport.Context, days: Int, height: CGFloat) -> some View {
        Group {
            #if targetEnvironment(simulator)
            switch context {
            case .day: DayView(usage: .sample)
            case .goal: GoalView(usage: .sample)
            default: TopAppsView(apps: DayUsage.sample.apps)
            }
            #else
            DeviceActivityReport(context, filter: filter(days: days))
            #endif
        }
        .frame(height: height)
    }

    private func filter(days: Int) -> DeviceActivityFilter {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let start = calendar.date(byAdding: .day, value: 1 - days, to: today) ?? today
        let end = calendar.date(byAdding: .day, value: 1, to: today) ?? .now
        return DeviceActivityFilter(segment: .hourly(during: DateInterval(start: start, end: end)), users: .all, devices: .init([.iPhone]))
    }
}

private struct StreakLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.foregroundStyle(Theme.accentText)
            configuration.title
        }
    }
}
