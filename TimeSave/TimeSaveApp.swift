import SwiftData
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
            .preferredColorScheme(model.appearance.colorScheme)
            .alert("Something is missing", isPresented: Binding(get: { model.setupError != nil }, set: { if !$0 { model.setupError = nil } })) {
                Button("OK") {}
            } message: {
                Text(model.setupError ?? "")
            }
        }
        .modelContainer(for: [Project.self, WorkSession.self])
    }
}

struct MainTabs: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") { HomeView() }
            Tab("Stats", systemImage: "chart.bar") { ComingSoonView(title: "Stats") }
            Tab("Limits", systemImage: "lock") { ComingSoonView(title: "Limits") }
            Tab("Timer", systemImage: "timer") { TimerView() }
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
