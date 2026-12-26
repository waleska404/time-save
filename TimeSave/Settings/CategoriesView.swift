import FamilyControls
import SwiftUI

struct CategoriesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                SettingsCard {
                    ForEach(model.categories) { category in
                        if category.id != model.categories.first?.id { SettingsDivider() }
                        NavigationLink(value: HomeRoute.category(category.id)) { row(category) }
                    }
                }
                NavigationLink(value: HomeRoute.category(nil)) {
                    Label("New category", systemImage: "plus")
                        .fontWeight(.heavy)
                        .foregroundStyle(Theme.accentText)
                        .frame(maxWidth: .infinity, minHeight: 28)
                        .card()
                        .contentShape(.rect)
                }
                Text("Each app is in just one category, so no minute counts twice.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                    .padding(6)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Categories")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ category: UsageCategory) -> some View {
        HStack(spacing: 12) {
            Circle().fill(Theme.category(category.colorIndex)).frame(width: 14, height: 14)
            VStack(alignment: .leading, spacing: 0) {
                Text(category.name).lineLimit(1)
                Text(category.kind.name).font(.footnote.weight(.regular)).foregroundStyle(Theme.secondary)
            }
            Spacer()
            Group {
                if category.isOther { Text("The rest") } else { Text("\(category.appCount) chosen") }
            }
            .fontWeight(.regular)
            .foregroundStyle(Theme.secondary)
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Theme.secondary).accessibilityHidden(true)
        }
        .frame(minHeight: 62)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Edits a copy, so leaving without saving changes nothing.
struct CategoryEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var draft: UsageCategory
    @State private var name: String
    @State private var isPicking = false
    @State private var isDeleting = false
    private let isNew: Bool

    init(category: UsageCategory?) {
        isNew = category == nil
        let draft = category ?? UsageCategory(id: UUID().uuidString, colorIndex: 0, kind: .neutral)
        _draft = State(initialValue: draft)
        _name = State(initialValue: draft.name)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Name").sectionLabel()
                    TextField("Name", text: $name)
                        .padding(14)
                        .background(Theme.track, in: .rect(cornerRadius: 16))
                    Text("Color").sectionLabel().padding(.top, 6)
                    colors
                }
                .card()

                // "Other" collects whatever is left, so it has no apps or type of its own.
                if !draft.isOther {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Type").sectionLabel()
                        Picker("Type", selection: $draft.kind) {
                            ForEach(CategoryKind.allCases, id: \.self) { Text($0.name) }
                        }
                        .pickerStyle(.segmented)
                        .controlSize(.large)
                    }
                    .card()
                }

                SettingsCard {
                    if !draft.isOther {
                        Button { isPicking = true } label: {
                            SettingsRow("Apps", value: draft.appCount == 0 ? Text("Choose") : Text("\(draft.appCount) chosen"), isLink: true)
                        }
                        .buttonStyle(.plain)
                        SettingsDivider()
                    }
                    Toggle("Count in the total", isOn: $draft.countsInTotal).frame(minHeight: 52)
                }

                if !isNew && !draft.isOther {
                    Button("Delete category", role: .destructive) { isDeleting = true }
                        .fontWeight(.bold)
                        .foregroundStyle(.red)
                        .frame(minHeight: 48)
                        .confirmationDialog("Delete this category?", isPresented: $isDeleting, titleVisibility: .visible) {
                            Button("Delete category", role: .destructive) {
                                model.delete(draft)
                                dismiss()
                            }
                        } message: {
                            Text("Its apps will go to Other.")
                        }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .safeAreaInset(edge: .bottom) {
            Button("Save", action: save)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(trimmedName.isEmpty)
                .opacity(trimmedName.isEmpty ? 0.5 : 1)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
        .navigationTitle(isNew ? "New category" : "Edit category")
        .navigationBarTitleDisplayMode(.inline)
        .familyActivityPicker(isPresented: $isPicking, selection: $draft.selection)
    }

    private var colors: some View {
        HStack {
            ForEach(Array(Self.colorNames.enumerated()), id: \.offset) { index, name in
                Button { draft.colorIndex = index } label: {
                    Circle().fill(Theme.category(index)).frame(width: 30, height: 30)
                        .frame(width: 44, height: 44)
                        .overlay { if draft.colorIndex == index { Circle().strokeBorder(Theme.ink, lineWidth: 3) } }
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(name)
                .accessibilityAddTraits(draft.colorIndex == index ? .isSelected : [])
            }
        }
    }

    private static let colorNames: [LocalizedStringKey] = ["Violet", "Orange", "Blue", "Yellow", "Green", "Gray"]

    private func save() {
        // A built-in name is kept as such, so it still follows the device language.
        draft.customName = trimmedName == draft.builtIn?.name ? nil : trimmedName
        model.save(draft)
        dismiss()
    }
}
