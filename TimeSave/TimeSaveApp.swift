import SwiftUI

@main
struct TimeSaveApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if model.hasOnboarded { MainTabs() } else { OnboardingFlow() }
            }
            .environment(model)
            .fontDesign(.rounded)
            .tint(Theme.accentText)
        }
    }
}

struct MainTabs: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") { HomeView() }
            Tab("Stats", systemImage: "chart.bar") { ComingSoonView(title: "Stats") }
            Tab("Limits", systemImage: "lock") { ComingSoonView(title: "Limits") }
            Tab("Timer", systemImage: "timer") { ComingSoonView(title: "Timer") }
        }
    }
}

/// Stands in for the sections that are not built yet.
struct ComingSoonView: View {
    var title: LocalizedStringKey

    var body: some View {
        ContentUnavailableView(title, systemImage: "hammer", description: Text("This section is not ready yet"))
            .background(Theme.background)
    }
}
