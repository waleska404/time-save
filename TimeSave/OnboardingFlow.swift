import FamilyControls
import SwiftUI

struct OnboardingFlow: View {
    enum Step: Hashable { case access, apps, goal }

    @Environment(AppModel.self) private var model
    @State private var path: [Step] = []

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $path) {
            WelcomeStep { path.append(.access) }
                .navigationDestination(for: Step.self) { step in
                    switch step {
                    case .access: AccessStep { path.append(.apps) }
                    case .apps: AppsStep { path.append(.goal) }
                    case .goal: GoalStep { model.finishOnboarding() }
                    }
                }
        }
        .alert("Something is missing", isPresented: Binding(get: { model.setupError != nil }, set: { if !$0 { model.setupError = nil } })) {
            Button("OK") {}
        } message: {
            Text(model.setupError ?? "")
        }
    }
}

private struct StepLayout<Content: View, Actions: View>: View {
    var number: Int?
    @ViewBuilder var content: Content
    @ViewBuilder var actions: Actions

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let number {
                    HStack(spacing: 6) {
                        ForEach(1..<4) { Capsule().fill($0 <= number ? Theme.accent : Theme.track).frame(height: 6) }
                    }
                    .padding(.bottom, 14)
                    .accessibilityElement()
                    .accessibilityLabel("Step \(number) of 3")
                }
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) { actions }.padding(.horizontal, 24).padding(.bottom, 12)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.heavy))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(Theme.accent, in: .capsule)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

private struct StepTitle: View {
    var title: LocalizedStringKey
    var message: LocalizedStringKey

    var body: some View {
        Text(title).font(.largeTitle.weight(.heavy)).accessibilityAddTraits(.isHeader)
        Text(message).foregroundStyle(Theme.secondary)
    }
}

private struct WelcomeStep: View {
    static let pattern: [TimeInterval] = [0, 0, 0, 0, 0, 0, 0, 6, 14, 8, 5, 9, 12, 18, 16, 7, 6, 13, 17, 12, 15, 20, 14, 0]
    var next: () -> Void

    var body: some View {
        StepLayout {
            DayDial(hours: Self.pattern).frame(width: 256).frame(maxWidth: .infinity).padding(.vertical, 24)
            StepTitle(title: "See where your day goes", message: "TimeSave measures your screen time and helps you cut it down. No account and no ads.")
        } actions: {
            Button("Get started", action: next).buttonStyle(PrimaryButtonStyle())
        }
    }
}

private struct AccessStep: View {
    @Environment(AppModel.self) private var model
    @State private var isAsking = false
    var next: () -> Void

    var body: some View {
        StepLayout(number: 1) {
            StepTitle(title: "We need your permission", message: "Your iPhone will ask for access to Screen Time. Without it we cannot measure or block.")
            VStack(alignment: .leading, spacing: 22) {
                row("chart.bar", "See your usage", "How long you spend in each app.")
                row("lock", "Block apps", "Only the ones you choose.")
                row("checkmark.shield", "Everything stays here", "Your data never leaves your iPhone.")
            }
            .padding(.top, 24)
        } actions: {
            Button("Allow access") {
                isAsking = true
                Task {
                    if await model.requestAccess() { next() }
                    isAsking = false
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isAsking)
        }
    }

    private func row(_ icon: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.accentText)
                .frame(width: 44, height: 44)
                .background(Theme.card, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text(title).fontWeight(.bold)
                Text(detail).foregroundStyle(Theme.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct AppsStep: View {
    @Environment(AppModel.self) private var model
    @State private var editing: UsageCategory?
    @State private var selection = FamilyActivitySelection()
    var next: () -> Void

    var body: some View {
        StepLayout(number: 2) {
            StepTitle(title: "Sort your apps", message: "Start with the ones you use most. The rest go to Other, and you can change it at any time.")
            VStack(spacing: 0) {
                ForEach(model.categories.filter { !$0.isOther }) { category in
                    Button {
                        selection = category.selection
                        editing = category
                    } label: {
                        HStack(spacing: 10) {
                            Circle().fill(Theme.category(category.colorIndex)).frame(width: 12, height: 12)
                            Text(category.name).fontWeight(.semibold).foregroundStyle(Theme.ink)
                            Spacer()
                            Group {
                                if category.appCount == 0 { Text("Choose") } else { Text("\(category.appCount) chosen") }
                            }
                            .fontWeight(.bold)
                            .foregroundStyle(Theme.accentText)
                        }
                        .frame(minHeight: 58)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .overlay(alignment: .top) {
                        if category.id != model.categories.first?.id { Theme.track.frame(height: 1) }
                    }
                }
            }
            .padding(.vertical, -12)
            .card()
            .padding(.top, 10)
        } actions: {
            Button("Continue", action: next).buttonStyle(PrimaryButtonStyle())
            Button("Not now", action: next).fontWeight(.bold).frame(minHeight: 44)
        }
        .familyActivityPicker(
            isPresented: Binding(get: { editing != nil }, set: { isShown in
                guard !isShown, let category = editing else { return }
                model.assign(selection, to: category)
                editing = nil
            }),
            selection: $selection
        )
    }
}

private struct GoalStep: View {
    @Environment(AppModel.self) private var model
    var finish: () -> Void

    var body: some View {
        @Bindable var model = model
        StepLayout(number: 3) {
            StepTitle(title: "How much distraction a day?", message: "The most you want to spend in Social and Entertainment. Productive time does not count.")
            HStack {
                step("minus", label: "Less", by: -15)
                Text((Double(model.goalMinutes) * 60).shortDuration)
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .contentTransition(.numericText())
                    .frame(maxWidth: .infinity)
                step("plus", label: "More", by: 15)
            }
            .padding(.vertical, 18)
            .card()
            .padding(.top, 14)
            Text("Every day within your limits adds to your streak.").font(.subheadline).foregroundStyle(Theme.secondary)
        } actions: {
            Button("Done", action: finish).buttonStyle(PrimaryButtonStyle())
        }
    }

    private func step(_ icon: String, label: LocalizedStringKey, by amount: Int) -> some View {
        Button {
            withAnimation(.snappy) { model.goalMinutes = min(max(model.goalMinutes + amount, 15), 480) }
        } label: {
            Image(systemName: icon).font(.title3.weight(.semibold)).foregroundStyle(Theme.ink)
                .frame(width: 52, height: 52)
                .background(Theme.track, in: .circle)
        }
        .accessibilityLabel(label)
    }
}
