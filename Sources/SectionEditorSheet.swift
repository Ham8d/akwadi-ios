import SwiftUI

struct SectionEditorSheet: View {
    @EnvironmentObject private var store: AkwadiStore
    @Environment(\.dismiss) private var dismiss

    let sectionToEdit: CodeSection?
    var onCreated: ((CodeSection) -> Void)?

    @State private var name: String
    @State private var selectedIcon: String
    @State private var selectedColor: SectionColor
    @FocusState private var isNameFocused: Bool

    init(sectionToEdit: CodeSection?, onCreated: ((CodeSection) -> Void)? = nil) {
        self.sectionToEdit = sectionToEdit
        self.onCreated = onCreated
        _name = State(initialValue: sectionToEdit?.name ?? "")
        _selectedIcon = State(initialValue: sectionToEdit?.icon ?? "folder.fill")
        _selectedColor = State(initialValue: sectionToEdit?.color ?? .indigo)
    }

    private var isEditing: Bool {
        sectionToEdit != nil
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private let iconColumns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 6)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    previewCard

                    VStack(alignment: .leading, spacing: 8) {
                        Text("اسم القسم")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.secondary)

                        TextField("مثال: أكواد شحن، خصومات، ألعاب...", text: $name)
                            .font(.body)
                            .focused($isNameFocused)
                            .padding(14)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    if !isEditing {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("اقتراحات سريعة")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.secondary)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(CodeSection.suggestedNames, id: \.self) { suggestion in
                                        Button {
                                            name = suggestion
                                        } label: {
                                            Text(suggestion)
                                                .font(.caption.weight(.semibold))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 7)
                                                .background(selectedColor.color.opacity(0.12))
                                                .foregroundColor(selectedColor.color)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("لون القسم")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.secondary)

                        HStack(spacing: 12) {
                            ForEach(SectionColor.allCases) { itemColor in
                                Button {
                                    selectedColor = itemColor
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(itemColor.color)
                                            .frame(width: 34, height: 34)

                                        if selectedColor == itemColor {
                                            Circle()
                                                .stroke(Color.primary, lineWidth: 2.5)
                                                .frame(width: 42, height: 42)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("أيقونة القسم")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.secondary)

                        LazyVGrid(columns: iconColumns, spacing: 10) {
                            ForEach(CodeSection.availableIcons, id: \.self) { symbol in
                                let isSelected = selectedIcon == symbol
                                Button {
                                    selectedIcon = symbol
                                } label: {
                                    Image(systemName: symbol)
                                        .font(.title3)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 46)
                                        .background(
                                            isSelected
                                                ? selectedColor.color
                                                : Color(.secondarySystemGroupedBackground)
                                        )
                                        .foregroundColor(isSelected ? .white : .primary)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle(isEditing ? "تعديل القسم" : "قسم جديد")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "حفظ" : "إنشاء") {
                        saveSection()
                    }
                    .font(.body.weight(.bold))
                    .disabled(trimmedName.isEmpty)
                }
            }
            .onAppear {
                if !isEditing {
                    isNameFocused = true
                }
            }
        }
    }

    private var previewCard: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(selectedColor.color.opacity(0.16))
                    .frame(width: 68, height: 68)

                Image(systemName: selectedIcon)
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundColor(selectedColor.color)
            }

            Text(trimmedName.isEmpty ? "معاينة القسم" : trimmedName)
                .font(.headline.weight(.bold))
                .foregroundColor(trimmedName.isEmpty ? .secondary : .primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func saveSection() {
        guard !trimmedName.isEmpty else { return }
        if let existing = sectionToEdit {
            store.updateSection(
                id: existing.id,
                name: trimmedName,
                icon: selectedIcon,
                color: selectedColor
            )
        } else {
            let created = store.addSection(
                name: trimmedName,
                icon: selectedIcon,
                color: selectedColor
            )
            onCreated?(created)
        }
        dismiss()
    }
}
