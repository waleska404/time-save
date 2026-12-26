import FamilyControls
import SwiftData
import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var hasAccess = false
    @State private var isErasing = false
    @State private var isNotificationHelpShown = false

    var body: some View {
        @Bindable var model = model
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                SettingsCard {
                    NavigationLink(value: HomeRoute.goal) {
                        SettingsRow("Daily goal", value: Text((Double(model.goalMinutes) * 60).shortDuration), isLink: true)
                    }
                    SettingsDivider()
                    NavigationLink(value: HomeRoute.categories) {
                        SettingsRow("Categories", value: Text(verbatim: "\(model.categories.count)"), isLink: true)
                    }
                }

                section("Notifications")
                SettingsCard {
                    Toggle("Close to the limit", isOn: notification(\.warnsNearLimit))
                        .frame(minHeight: 52)
                    SettingsDivider()
                    Toggle("Daily summary", isOn: notification(\.sendsDailySummary))
                        .frame(minHeight: 52)
                }
                note("We warn you when you have 10 minutes left. The summary arrives at \(Reminders.summaryTime).")

                section("Appearance")
                Picker("Appearance", selection: $model.appearance) {
                    ForEach(Appearance.allCases, id: \.self) { Text($0.name) }
                }
                .pickerStyle(.segmented)
                .controlSize(.large)

                section("Privacy")
                SettingsCard {
                    Button(action: changeAccess) {
                        SettingsRow("Screen Time access", value: Text(hasAccess ? "On" : "Off"), isLink: true)
                    }
                    SettingsDivider()
                    Button { isErasing = true } label: {
                        Text("Delete all data")
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .confirmationDialog("Delete all data?", isPresented: $isErasing, titleVisibility: .visible) {
                        Button("Delete everything", role: .destructive, action: erase)
                    } message: {
                        Text("Your categories, streak, projects and sessions will be deleted. This cannot be undone.")
                    }
                }
                note("Your data is stored only on this iPhone.")
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: readAccess)
        .onChange(of: scenePhase) { if scenePhase == .active { readAccess() } }
        .alert("Notifications are off", isPresented: $isNotificationHelpShown) {
            Button("Open Settings", action: openSystemSettings)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Allow TimeSave notifications in your iPhone's Settings.")
        }
    }

    private func section(_ title: LocalizedStringKey) -> some View {
        Text(title).sectionLabel().padding(.horizontal, 6).padding(.top, 8).accessibilityAddTraits(.isHeader)
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.footnote).foregroundStyle(Theme.secondary).padding(.horizontal, 6)
    }

    /// Turning a notification on asks for permission first, and stays off without it.
    private func notification(_ setting: ReferenceWritableKeyPath<AppModel, Bool>) -> Binding<Bool> {
        Binding {
            model[keyPath: setting]
        } set: { isOn in
            guard isOn else { return model[keyPath: setting] = false }
            Task {
                if await Reminders.requestPermission() {
                    model[keyPath: setting] = true
                } else {
                    isNotificationHelpShown = true
                }
            }
        }
    }

    private func readAccess() {
        let status = AuthorizationCenter.shared.authorizationStatus
        hasAccess = status != .notDetermined && status != .denied
    }

    private func changeAccess() {
        if hasAccess { return openSystemSettings() }
        Task {
            if await model.requestAccess() { model.restartGoal() }
            readAccess()
        }
    }

    private func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
    }

    private func erase() {
        do {
            for session in try context.fetch(FetchDescriptor<WorkSession>()) { context.delete(session) }
            for project in try context.fetch(FetchDescriptor<Project>()) { context.delete(project) }
            try context.save()
            model.eraseAll()
        } catch {
            context.rollback()
            model.setupError = String(localized: "Your data could not be deleted. Try again.")
        }
    }
}

struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .fontWeight(.semibold)
            .tint(Theme.accent)
            .padding(.vertical, -12)
            .card()
    }
}

struct SettingsDivider: View {
    var body: some View { Theme.track.frame(height: 1) }
}

struct SettingsRow: View {
    var title: LocalizedStringKey
    var value: Text
    var isLink: Bool

    init(_ title: LocalizedStringKey, value: Text, isLink: Bool = false) {
        self.title = title
        self.value = value
        self.isLink = isLink
    }

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            value.fontWeight(.regular).foregroundStyle(Theme.secondary)
            if isLink {
                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Theme.secondary).accessibilityHidden(true)
            }
        }
        .frame(minHeight: 52)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
