import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject private var store: AkwadiStore

    @State private var showingAddSheet = false
    @State private var showingCreateSectionSheet = false
    @State private var showingManageSectionsSheet = false
    @State private var showingHistorySheet = false
    @State private var editingSection: CodeSection?
    @State private var sectionPendingClear: CodeSection?
    @State private var sectionPendingDelete: CodeSection?
    @State private var searchText = ""

    private var currentSection: CodeSection {
        store.activeSection
    }

    private var filteredItems: [(offset: Int, element: CodeItem)] {
        let enumerated = Array(currentSection.items.enumerated())
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return enumerated }
        return enumerated.filter {
            $0.element.value.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    sectionsRibbon
                        .padding(.top, 6)
                        .padding(.bottom, 10)

                    if currentSection.items.isEmpty {
                        emptyStateView
                    } else {
                        activeSectionContent
                    }
                }

                if let message = store.toastMessage {
                    toastView(message: message)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    HStack(spacing: 12) {
                        Button {
                            showingManageSectionsSheet = true
                        } label: {
                            Image(systemName: "square.grid.2x2")
                                .font(.body.weight(.semibold))
                        }
                        .accessibilityLabel("إدارة الأقسام")

                        Button {
                            showingHistorySheet = true
                        } label: {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: "clock.arrow.circlepath")
                                    .font(.body.weight(.semibold))

                                if !store.copiedHistory.isEmpty {
                                    Circle()
                                        .fill(Color.accentColor)
                                        .frame(width: 8, height: 8)
                                        .offset(x: 3, y: -3)
                                }
                            }
                        }
                        .accessibilityLabel("سجل المنسوخات")
                    }
                }

                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Image("AppLogo")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 26, height: 26)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            .shadow(color: Color.black.opacity(0.15), radius: 2, x: 0, y: 1)

                        Text("أكوادي")
                            .font(.headline.weight(.bold))
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("إضافة أكواد")
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddCodesSheet(initialSectionId: currentSection.id)
                    .environmentObject(store)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            .sheet(isPresented: $showingCreateSectionSheet) {
                SectionEditorSheet(sectionToEdit: nil)
                    .environmentObject(store)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            .sheet(item: $editingSection) { section in
                SectionEditorSheet(sectionToEdit: section)
                    .environmentObject(store)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            .sheet(isPresented: $showingManageSectionsSheet) {
                ManageSectionsSheet()
                    .environmentObject(store)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            .sheet(isPresented: $showingHistorySheet) {
                CopiedHistorySheet()
                    .environmentObject(store)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            .alert(
                "مسح أكواد القسم",
                isPresented: Binding(
                    get: { sectionPendingClear != nil },
                    set: { if !$0 { sectionPendingClear = nil } }
                ),
                presenting: sectionPendingClear
            ) { section in
                Button("إلغاء", role: .cancel) {}
                Button("مسح الكل", role: .destructive) {
                    withAnimation {
                        store.clearSection(id: section.id)
                    }
                }
            } message: { section in
                Text("هل أنت متأكد من حذف جميع الأكواد داخل قسم «\(section.name)» (\(section.items.count))؟")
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
                Button("حذف القسم", role: .destructive) {
                    withAnimation {
                        store.deleteSection(id: section.id)
                    }
                }
            } message: { section in
                Text("سيتم حذف قسم «\(section.name)» مع جميع الأكواد بداخله (\(section.items.count)).")
            }
            .onChange(of: store.selectedSectionId) { _ in
                searchText = ""
            }
        }
    }

    // MARK: - Sections Horizontal Bar

    private var sectionsRibbon: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(store.sections) { section in
                        let isSelected = section.id == currentSection.id
                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                store.selectedSectionId = section.id
                            }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: section.icon)
                                    .font(.caption.weight(.bold))

                                Text(section.name)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)

                                Text("\(section.items.count)")
                                    .font(.caption2.weight(.bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        isSelected
                                            ? Color.white.opacity(0.24)
                                            : section.color.color.opacity(0.14)
                                    )
                                    .foregroundColor(isSelected ? .white : section.color.color)
                                    .clipShape(Capsule())
                            }
                            .padding(.horizontal, 13)
                            .padding(.vertical, 9)
                            .background(
                                isSelected
                                    ? section.color.color
                                    : Color(.secondarySystemGroupedBackground)
                            )
                            .foregroundColor(isSelected ? .white : .primary)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .stroke(
                                        isSelected
                                            ? Color.clear
                                            : Color(.separator).opacity(0.3),
                                        lineWidth: 1
                                    )
                            )
                            .shadow(
                                color: isSelected ? section.color.color.opacity(0.28) : Color.clear,
                                radius: 6,
                                x: 0,
                                y: 3
                            )
                        }
                        .buttonStyle(.plain)
                        .id(section.id)
                        .contextMenu {
                            Button {
                                editingSection = section
                            } label: {
                                Label("تعديل القسم", systemImage: "pencil")
                            }

                            if !section.items.isEmpty {
                                Button(role: .destructive) {
                                    sectionPendingClear = section
                                } label: {
                                    Label("مسح أكواد القسم", systemImage: "eraser")
                                }
                            }

                            Button(role: .destructive) {
                                sectionPendingDelete = section
                            } label: {
                                Label("حذف القسم", systemImage: "trash")
                            }
                        }
                    }

                    Button {
                        showingCreateSectionSheet = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "plus")
                                .font(.caption.weight(.bold))
                            Text("قسم جديد")
                                .font(.subheadline.weight(.semibold))
                        }
                        .padding(.horizontal, 13)
                        .padding(.vertical, 9)
                        .background(Color.accentColor.opacity(0.12))
                        .foregroundColor(.accentColor)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
            .onChange(of: store.selectedSectionId) { newId in
                withAnimation(.easeInOut(duration: 0.25)) {
                    proxy.scrollTo(newId, anchor: .center)
                }
            }
        }
    }

    // MARK: - Active Section Content

    private var activeSectionContent: some View {
        ScrollView {
            VStack(spacing: 12) {
                sectionSummaryCard

                searchBarView

                HStack {
                    Label("اضغط على أي خانة للنسخ والحذف تلقائياً", systemImage: "hand.tap")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Spacer()

                    if !searchText.isEmpty {
                        Text("النتائج: \(filteredItems.count)")
                            .font(.caption.weight(.bold))
                            .foregroundColor(currentSection.color.color)
                    }
                }
                .padding(.horizontal, 4)

                if filteredItems.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        Text("لا توجد نتائج مطابقة للبحث")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredItems, id: \.element.id) { entry in
                            CodeCardView(
                                index: entry.offset + 1,
                                item: entry.element,
                                accentColor: currentSection.color.color,
                                otherSections: store.sections.filter { $0.id != currentSection.id },
                                onCopyAndDelete: {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                        store.copyAndDelete(entry.element, in: currentSection.id)
                                    }
                                },
                                onCopyOnly: {
                                    store.copyOnly(entry.element, in: currentSection.id)
                                },
                                onMoveToSection: { targetId in
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                        store.moveCode(entry.element, from: currentSection.id, to: targetId)
                                    }
                                },
                                onDeleteOnly: {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                        store.deleteOnly(entry.element, in: currentSection.id)
                                    }
                                }
                            )
                            .transition(
                                .asymmetric(
                                    insertion: .opacity.combined(with: .scale(scale: 0.96)),
                                    removal: .scale(scale: 0.9).combined(with: .opacity)
                                )
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 96)
        }
    }

    private var sectionSummaryCard: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(currentSection.color.color.opacity(0.14))
                    .frame(width: 44, height: 44)

                Image(systemName: currentSection.icon)
                    .font(.title3.weight(.semibold))
                    .foregroundColor(currentSection.color.color)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(currentSection.name)
                    .font(.headline.weight(.bold))
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Text("المتبقي: \(currentSection.items.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(currentSection.color.color)

                    Text("•")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Button {
                        showingHistorySheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.caption2.weight(.bold))
                            Text("سجل المنسوخات: \(store.copiedHistory.count)")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()

            Menu {
                Button {
                    showingAddSheet = true
                } label: {
                    Label("إضافة أكواد للقسم", systemImage: "plus.circle")
                }

                Button {
                    showingHistorySheet = true
                } label: {
                    Label("سجل المنسوخات (\(store.copiedHistory.count))", systemImage: "clock.arrow.circlepath")
                }

                Button {
                    editingSection = currentSection
                } label: {
                    Label("تعديل القسم", systemImage: "pencil")
                }

                Divider()

                Button(role: .destructive) {
                    sectionPendingClear = currentSection
                } label: {
                    Label("مسح أكواد القسم", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis.circle.fill")
                    .font(.title2)
                    .foregroundColor(.secondary.opacity(0.8))
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color(.separator).opacity(0.22), lineWidth: 1)
        )
    }

    private var searchBarView: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
                .font(.subheadline)

            TextField("بحث في أكواد «\(currentSection.name)»...", text: $searchText)
                .font(.subheadline)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 18) {
            Spacer()

            ZStack {
                Circle()
                    .fill(currentSection.color.color.opacity(0.12))
                    .frame(width: 104, height: 104)

                Image("AppLogo")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: currentSection.color.color.opacity(0.3), radius: 10, x: 0, y: 5)
            }

            VStack(spacing: 6) {
                Text("قسم «\(currentSection.name)» فارغ")
                    .font(.title3.weight(.bold))

                Text("ألصق قائمة الأكواد ليتم وضع كل كود في خانة مستقلة.\nوبمجرد نسخ أي كود يُحذف تلقائياً ويُحفظ في سجل المنسوخات.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
            }

            VStack(spacing: 10) {
                Button {
                    showingAddSheet = true
                } label: {
                    Label("إضافة أكواد إلى «\(currentSection.name)»", systemImage: "plus")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .background(currentSection.color.color)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .shadow(color: currentSection.color.color.opacity(0.28), radius: 8, x: 0, y: 4)
                }

                if !store.copiedHistory.isEmpty {
                    Button {
                        showingHistorySheet = true
                    } label: {
                        Label("سجل المنسوخات (\(store.copiedHistory.count))", systemImage: "clock.arrow.circlepath")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.primary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(Capsule())
                    }
                }

                Button {
                    showingCreateSectionSheet = true
                } label: {
                    Label("إنشاء قسم جديد", systemImage: "folder.badge.plus")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(currentSection.color.color)
                        .padding(.vertical, 4)
                }
            }
            .padding(.top, 4)

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Floating Toast

    private func toastView(message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundColor(.green)

            Text(message)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white)
                .lineLimit(1)

            Spacer(minLength: 4)

            if store.lastRemoved != nil {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        store.undoLastDelete()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.caption.weight(.bold))
                        Text("تراجع")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundColor(.yellow)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(Color(red: 0.11, green: 0.12, blue: 0.15).opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.22), radius: 10, x: 0, y: 4)
    }
}

// MARK: - Code Card View

private struct CodeCardView: View {
    let index: Int
    let item: CodeItem
    let accentColor: Color
    let otherSections: [CodeSection]
    let onCopyAndDelete: () -> Void
    let onCopyOnly: () -> Void
    let onMoveToSection: (UUID) -> Void
    let onDeleteOnly: () -> Void

    var body: some View {
        Button(action: onCopyAndDelete) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(accentColor)
                    .frame(width: 4, height: 36)

                Text("\(index)")
                    .font(.caption.weight(.bold))
                    .foregroundColor(accentColor)
                    .frame(minWidth: 28, minHeight: 28)
                    .background(accentColor.opacity(0.12))
                    .clipShape(Circle())

                Text(item.value)
                    .font(.system(size: 16, weight: .semibold, design: .monospaced))
                    .foregroundColor(.primary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .leftToRight)

                HStack(spacing: 5) {
                    Image(systemName: "doc.on.doc.fill")
                        .font(.caption.weight(.semibold))
                    Text("نسخ")
                        .font(.subheadline.weight(.bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(accentColor)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color(.separator).opacity(0.22), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(CardPressButtonStyle())
        .contextMenu {
            Button(action: onCopyAndDelete) {
                Label("نسخ وحذف", systemImage: "doc.on.doc.fill")
            }

            Button(action: onCopyOnly) {
                Label("نسخ بدون حذف", systemImage: "doc.on.doc")
            }

            if !otherSections.isEmpty {
                Menu {
                    ForEach(otherSections) { target in
                        Button {
                            onMoveToSection(target.id)
                        } label: {
                            Label(target.name, systemImage: target.icon)
                        }
                    }
                } label: {
                    Label("نقل إلى قسم آخر", systemImage: "arrow.right.arrow.left")
                }
            }

            Divider()

            Button(role: .destructive, action: onDeleteOnly) {
                Label("حذف الكود", systemImage: "trash")
            }
        }
    }
}

private struct CardPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
