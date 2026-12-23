import SwiftUI

struct ManageSectionsSheet: View {
    @EnvironmentObject private var store: AkwadiStore
    @Environment(\.dismiss) private var dismiss

    @State private var showingCreateSheet = false
    @State private var showingHistorySheet = false
    @State private var editingSection: CodeSection?
    @State private var sectionPendingDelete: CodeSection?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image("AppLogo")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: Color.black.opacity(0.18), radius: 5, x: 0, y: 2)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("تطبيق أكوادي")
                                .font(.headline.weight(.bold))

                            Text("تنظيم ونسخ الأكواد بضغطة واحدة")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()
                    }
                    .padding(.vertical, 4)

                    HStack(spacing: 12) {
                        statTile(
                            title: "الأكواد المتبقية",
                            value: "\(store.totalRemainingCount)",
                            icon: "tray.full.fill",
                            color: .indigo
                        )

                        Button {
                            showingHistorySheet = true
                        } label: {
                            statTile(
                                title: "سجل المنسوخات",
                                value: "\(store.copiedHistory.count)",
                                icon: "clock.arrow.circlepath",
                                color: .green
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))

                    Button {
                        showingHistorySheet = true
                    } label: {
                        HStack {
                            Label("فتح سجل الأكواد المنسوخة", systemImage: "clock.arrow.circlepath")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.primary)
                            Spacer()
                            Text("\(store.copiedHistory.count)")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.green)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.green.opacity(0.14))
                                .clipShape(Capsule())
                            Image(systemName: "chevron.left")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Section {
                    ForEach(store.sections) { section in
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(section.color.color.opacity(0.15))
                                    .frame(width: 38, height: 38)

                                Image(systemName: section.icon)
                                    .font(.body.weight(.semibold))
                                    .foregroundColor(section.color.color)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(section.name)
                                    .font(.body.weight(.semibold))
                                Text("\(section.items.count) كود")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            if section.id == store.selectedSectionId {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(section.color.color)
                            }

                            Button {
                                editingSection = section
                            } label: {
                                Image(systemName: "pencil.circle.fill")
                                    .font(.title3)
                                    .foregroundColor(.secondary.opacity(0.7))
                            }
                            .buttonStyle(.borderless)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            store.selectedSectionId = section.id
                            dismiss()
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                sectionPendingDelete = section
                            } label: {
                                Label("حذف", systemImage: "trash")
                            }

                            Button {
                                editingSection = section
                            } label: {
                                Label("تعديل", systemImage: "pencil")
                            }
                            .tint(.orange)
                        }
                    }
                    .onMove { source, destination in
                        store.moveSections(from: source, to: destination)
                    }
                } header: {
                    Text("الأقسام (\(store.sections.count))")
                } footer: {
                    Text("يمكنك تعديل أو حذف أي قسم بالسحب، أو إنشاء أقسام مخصصة لتنظيم أكوادك.")
                }

                Section {
                    Button {
                        showingCreateSheet = true
                    } label: {
                        Label("إنشاء قسم جديد", systemImage: "plus.circle.fill")
                            .font(.body.weight(.semibold))
                            .foregroundColor(.accentColor)
                    }
                }
            }
            .navigationTitle("الأقسام والإحصائيات")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    EditButton()
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("تم") {
                        dismiss()
                    }
                    .font(.body.weight(.bold))
                }
            }
            .sheet(isPresented: $showingCreateSheet) {
                SectionEditorSheet(sectionToEdit: nil)
                    .environmentObject(store)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            .sheet(isPresented: $showingHistorySheet) {
                CopiedHistorySheet()
                    .environmentObject(store)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            .sheet(item: $editingSection) { section in
                SectionEditorSheet(sectionToEdit: section)
                    .environmentObject(store)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            .alert(
                "حذف القسم",
                isPresented: Binding(
                    get: { sectionPendingDelete != nil },
                    set: { if !$0 { sectionPendingDelete = nil } }
                ),
                presenting: sectionPendingDelete
            ) { section in
                Button("إلغاء", role: .cancel) {}
                Button("حذف", role: .destructive) {
                    store.deleteSection(id: section.id)
                }
            } message: { section in
                Text("هل تريد حذف قسم «\(section.name)» وجميع الأكواد بداخله (\(section.items.count))؟")
            }
        }
    }

    private func statTile(title: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.headline.weight(.bold))
                Text(title)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(10)
        .background(color.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
