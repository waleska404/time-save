import SwiftUI

struct GoalSettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var minutes: Int

    init(minutes: Int) { _minutes = State(initialValue: minutes) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("The most you want to spend in your distracting categories. Productive time does not count.")
                    .foregroundStyle(Theme.secondary)
                    .padding(.horizontal, 6)
                GoalStepper(minutes: $minutes)
            }
            .padding(.horizontal, 16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .safeAreaInset(edge: .bottom) {
            Button("Save") {
                model.saveGoal(minutes)
                dismiss()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
        .navigationTitle("Daily goal")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct GoalStepper: View {
    @Binding var minutes: Int

    var body: some View {
        HStack {
            step("minus", label: "Less", by: -15)
            Text((Double(minutes) * 60).shortDuration)
                .font(.system(size: 44, weight: .heavy, design: .rounded))
                .contentTransition(.numericText())
                .frame(maxWidth: .infinity)
            step("plus", label: "More", by: 15)
        }
        .padding(.vertical, 18)
        .card()
    }

    private func step(_ icon: String, label: LocalizedStringKey, by amount: Int) -> some View {
        Button {
            withAnimation(.snappy) { minutes = min(max(minutes + amount, 15), 480) }
        } label: {
            Image(systemName: icon).font(.title3.weight(.semibold)).foregroundStyle(Theme.ink)
                .frame(width: 52, height: 52)
                .background(Theme.track, in: .circle)
        }
        .accessibilityLabel(label)
    }
}
