import DeviceActivity
import SwiftUI

enum HomeRoute: Hashable {
    case streak, settings, goal, categories
    /// A category to edit, or nil for a new one.
    case category(UsageCategory.ID?)
}

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var isBlockInfoShown = false

    var body: some View {
        NavigationStack {
            content
                .toolbarVisibility(.hidden, for: .navigationBar)
                .navigationDestination(for: HomeRoute.self) { route in
                    switch route {
                    case .streak: StreakView()
                    case .settings: SettingsView()
                    case .goal: GoalSettingsView(minutes: model.goalMinutes)
                    case .categories: CategoriesView()
                    case .category(let id): CategoryEditor(category: model.categories.first { $0.id == id })
                    }
                }
        }
        .onChange(of: scenePhase) { if scenePhase == .active { model.refresh() } }
    }

    private var content: some View {
        ScrollView {
            VStack(spacing: 10) {
                header
                ReportView(context: .day, days: 8).frame(height: DayView.height)
                HStack(spacing: 10) {
                    ReportView(context: .goal).frame(height: GoalView.height)
                    blockButton
                }
                ReportView(context: .topApps).frame(height: TopAppsView.height)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .alert("This section is not ready yet", isPresented: $isBlockInfoShown) { Button("OK") {} }
    }

    private var header: some View {
        HStack {
            Text("Today").font(.title.weight(.heavy)).accessibilityAddTraits(.isHeader)
            Spacer()
            NavigationLink(value: HomeRoute.streak) {
                Label("\(model.streak.current) days", systemImage: "flame")
                    .font(.headline.weight(.heavy))
                    .labelStyle(StreakLabelStyle())
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(Theme.card, in: .capsule)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Streak: \(model.streak.current) days")
            NavigationLink(value: HomeRoute.settings) { RoundIcon(name: "gearshape") }
                .accessibilityLabel("Settings")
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
}

/// A report drawn by the UsageReport extension, the only place that can read usage.
struct ReportView: View {
    @Environment(AppModel.self) private var model
    var context: DeviceActivityReport.Context
    var days = 1

    var body: some View { report.id(model.reportVersion) }

    @ViewBuilder
    private var report: some View {
        #if targetEnvironment(simulator)
        switch context {
        case .day: DayView(usage: .sample)
        case .goal: GoalView(usage: .sample)
        case .remaining: RemainingView(usage: .sample)
        default: TopAppsView(apps: DayUsage.sample.apps)
        }
        #else
        DeviceActivityReport(context, filter: filter)
        #endif
    }

    private var filter: DeviceActivityFilter {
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
