import SwiftData
import SwiftUI

/// Selectable projects in a row. A long press renames or deletes one.
struct ProjectPicker: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Project.createdAt) private var projects: [Project]
    /// The id of the selected project, or empty for none.
    @Binding var selection: String

    @State private var isNaming = false
    @State private var renaming: Project?
    @State private var deleting: Project?
    @State private var name = ""

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                chip(Text("No project"), isOn: !projects.contains { $0.id.uuidString == selection }) { selection = "" }
                ForEach(projects) { project in
                    chip(Text(project.name), isOn: project.id.uuidString == selection) { selection = project.id.uuidString }
                        .contextMenu {
                            Button("Rename", systemImage: "pencil") {
                                name = project.name
                                renaming = project
                                isNaming = true
                            }
                            Button("Delete", systemImage: "trash", role: .destructive) { deleting = project }
                        }
                }
                Button {
                    name = ""
                    renaming = nil
                    isNaming = true
                } label: {
                    Label("New project", systemImage: "plus")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.accentText)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
        }
        .scrollIndicators(.hidden)
        .alert(renaming == nil ? "New project" : "Rename project", isPresented: $isNaming) {
            TextField("Name", text: $name)
            Button("Save", action: saveName).disabled(trimmedName.isEmpty)
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog(
            "Delete this project?",
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible,
            presenting: deleting
        ) { project in
            Button("Delete project", role: .destructive) {
                if project.id.uuidString == selection { selection = "" }
                context.delete(project)
                try? context.save()
            }
        } message: { _ in
            Text("Its sessions are kept without a project.")
        }
    }

    private func chip(_ title: Text, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            title
                .font(.subheadline.weight(.bold))
                .foregroundStyle(isOn ? .white : Theme.ink)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(isOn ? Theme.accent : Theme.track, in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func saveName() {
        guard !trimmedName.isEmpty else { return }
        if let renaming {
            renaming.name = trimmedName
        } else {
            let project = Project(name: trimmedName)
            context.insert(project)
            selection = project.id.uuidString
        }
        try? context.save()
    }
}
