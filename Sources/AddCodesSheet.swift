import SwiftUI
import UIKit

struct AddCodesSheet: View {
    @EnvironmentObject private var store: AkwadiStore
    @Environment(\.dismiss) private var dismiss

    @State private var targetSectionId: UUID
    @State private var inputText = ""
    @State private var skipDuplicates = false
    @State private var showingNewSectionSheet = false
    @FocusState private var isEditorFocused: Bool

    init(initialSectionId: UUID) {
        _targetSectionId = State(initialValue: initialSectionId)
    }

    private var selectedSection: CodeSection {
        store.sections.first(where: { $0.id == targetSectionId }) ?? store.activeSection
    }

    private var parsedCount: Int {
        AkwadiStore.parseLines(from: inputText).count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                sectionPickerRow

                HStack(spacing: 8) {
                    Button {
                        if let clipboardText = UIPasteboard.general.string, !clipboardText.isEmpty {
                            if inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                inputText = clipboardText
                            } else {
                                inputText += "\n" + clipboardText
                            }
                        }
                    } label: {
                        Label("لصق من الحافظة", systemImage: "doc.on.clipboard")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(selectedSection.color.color.opacity(0.14))
                            .foregroundColor(selectedSection.color.color)
                            .clipShape(Capsule())
                    }

                    Button {
                        skipDuplicates.toggle()
                    } label: {
                        Label("تجاهل المكرر", systemImage: skipDuplicates ? "checkmark.circle.fill" : "circle")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                skipDuplicates
                                    ? Color.green.opacity(0.15)
                                    : Color(.secondarySystemGroupedBackground)
                            )
                            .foregroundColor(skipDuplicates ? .green : .secondary)
                            .clipShape(Capsule())
                    }

                    Spacer()

                    if !inputText.isEmpty {
                        Button(role: .destructive) {
                            inputText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .foregroundColor(.red.opacity(0.75))
                        }
                    }
                }

                ZStack(alignment: .topTrailing) {
                    TextEditor(text: $inputText)
                        .font(.system(size: 15, weight: .regular, design: .monospaced))
                        .focused($isEditorFocused)
                        .scrollContentBackground(.hidden)
                        .padding(10)
                        .environment(\.layoutDirection, .leftToRight)

                    if inputText.isEmpty {
                        Text("اكتب أو ألصق قائمة الأكواد هنا...\nكل كود في سطر جديد ليتم وضعه في خانة مستقلة")
                            .font(.subheadline)
                            .foregroundColor(.secondary.opacity(0.75))
                            .multilineTextAlignment(.trailing)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 18)
                            .allowsHitTesting(false)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color(.separator).opacity(0.35), lineWidth: 1)
                )

                Button {
                    let added = store.addCodes(
                        from: inputText,
                        to: selectedSection.id,
                        skipDuplicates: skipDuplicates
                    )
                    if added > 0 {
                        dismiss()
                    }
                } label: {
                    Text(
                        parsedCount > 0
                            ? "إضافة \(parsedCount) كود إلى «\(selectedSection.name)»"
                            : "إضافة إلى «\(selectedSection.name)»"
                    )
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(parsedCount > 0 ? selectedSection.color.color : Color.gray.opacity(0.4))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .disabled(parsedCount == 0)
            }
            .padding(16)
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("إضافة أكواد")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingNewSectionSheet) {
                SectionEditorSheet(sectionToEdit: nil) { created in
                    targetSectionId = created.id
                }
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
            }
            .onAppear {
                isEditorFocused = true
            }
        }
    }

    private var sectionPickerRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("اختر القسم:")
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.sections) { section in
                        let isSelected = section.id == selectedSection.id
                        Button {
                            targetSectionId = section.id
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: section.icon)
                                    .font(.caption)
                                Text(section.name)
                                    .font(.subheadline.weight(.semibold))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                isSelected
                                    ? section.color.color
                                    : Color(.secondarySystemGroupedBackground)
                            )
                            .foregroundColor(isSelected ? .white : .primary)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        showingNewSectionSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.caption.weight(.bold))
                            Text("قسم جديد")
                                .font(.subheadline.weight(.semibold))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.accentColor.opacity(0.12))
                        .foregroundColor(.accentColor)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
