import SwiftUI

struct ActiveSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var isDiscarding = false
    var projectName: String
    var finish: (_ saving: Bool) -> Void

    var body: some View {
        VStack {
            HStack {
                Button { dismiss() } label: { RoundIcon(name: "chevron.down") }.accessibilityLabel("Minimize")
                Spacer()
                Button { isDiscarding = true } label: { RoundIcon(name: "trash") }.accessibilityLabel("Discard session")
            }
            if let timer = model.timer { content(timer) }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .fontDesign(.rounded)
        .confirmationDialog("Discard this session?", isPresented: $isDiscarding, titleVisibility: .visible) {
            Button("Discard session", role: .destructive) { finish(false) }
        } message: {
            Text("The time will not be saved.")
        }
    }

    private func content(_ timer: RunningTimer) -> some View {
        VStack {
            Text(projectName).font(.title.weight(.heavy)).multilineTextAlignment(.center)
            Text("Since \(timer.start.formatted(date: .omitted, time: .shortened))")
                .fontWeight(.semibold)
                .foregroundStyle(Theme.secondary)
            Spacer()
            TimelineView(.periodic(from: timer.start, by: 1)) { timeline in
                Text(timer.elapsed(at: timeline.date).clock)
                    .font(.system(size: 84, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            Text(timer.isPaused ? "Paused" : " ").font(.headline).foregroundStyle(Theme.secondary)
                .accessibilityHidden(!timer.isPaused)
            Spacer()
            VStack(spacing: 10) {
                Button(timer.isPaused ? "Resume" : "Pause") { model.togglePause() }
                    .buttonStyle(SecondaryButtonStyle())
                Button("Finish and save") { finish(true) }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.heavy))
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(Theme.card, in: .capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
