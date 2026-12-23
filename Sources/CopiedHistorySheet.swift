import SwiftUI

struct CopiedHistorySheet: View {
    @EnvironmentObject private var store: AkwadiStore
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var selectedSectionFilter: String? = nil
    @State private var showingClearAlert = false
    @State private var localBanner: String?
    @State private var bannerTask: Task<Void, Never>?

    private var availableSectionNames: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for item in store.copiedHistory {
            if !seen.contains(item.sectionName) {
                seen.insert(item.sectionName)
                result.append(item.sectionName)
            }
        }
        return result
    }

    private var filteredHistory: [CopiedHistoryItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.copiedHistory.filter { entry in
            let matchesSection = selectedSectionFilter == nil || entry.sectionName == selectedSectionFilter
            let matchesQuery = query.isEmpty
                || entry.value.localizedCaseInsensitiveContains(query)
                || entry.sectionName.localizedCaseInsensitiveContains(query)
            return matchesSection && matchesQuery
        }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar")
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter
    }()

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if store.copiedHistory.isEmpty {
                    emptyHistoryView
                } else {
                    historyContentView
                }

                if let banner = localBanner {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text(banner)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color(red: 0.11, green: 0.12, blue: 0.15).opacity(0.95))
                    .clipShape(Capsule())
                    .shadow(color: Color.black.opacity(0.22), radius: 8, x: 0, y: 4)
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationTitle("سجل المنسوخات")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if !store.copiedHistory.isEmpty {
                        Menu {
                            Button {
                                store.copyAllHistory(filteredHistory)
                                showLocalBanner("تم نسخ \(filteredHistory.count) كود")
                            } label: {
                                Label("نسخ جميع الأكواد الظاهرة", systemImage: "doc.on.doc")
                            }

                            Divider()

                            Button(role: .destructive) {
                                showingClearAlert = true
                            } label: {
                                Label("مسح السجل بالكامل", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.body.weight(.semibold))
                        }
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("تم") {
                        dismiss()
                    }
                    .font(.body.weight(.bold))
                }
            }
            .alert("مسح سجل المنسوخات", isPresented: $showingClearAlert) {
                Button("إلغاء", role: .cancel) {}
                Button("مسح الكل", role: .destructive) {
                    withAnimation {
                        store.clearHistory()
                    }
                }
            } message: {
                Text("هل أنت متأكد من حذف جميع الأكواد المحفوظة في السجل (\(store.copiedHistory.count))؟")
            }
        }
    }

    private var emptyHistoryView: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.12))
                    .frame(width: 84, height: 84)

                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundColor(.accentColor)
            }

            Text("سجل المنسوخات فارغ")
                .font(.title3.weight(.bold))

            Text("كل كود تقوم بنسخه من قوائمك سيُحفظ هنا تلقائياً\nلتتمكن من الرجوع إليه أو استعادته في أي وقت.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var historyContentView: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                        .font(.subheadline)

                    TextField("بحث في الأكواد المنسوخة...", text: $searchText)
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

                if availableSectionNames.count > 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            filterChip(title: "الكل (\(store.copiedHistory.count))", isSelected: selectedSectionFilter == nil) {
                                selectedSectionFilter = nil
                            }

                            ForEach(availableSectionNames, id: \.self) { name in
                                filterChip(title: name, isSelected: selectedSectionFilter == name) {
                                    selectedSectionFilter = name
                                }
                            }
                        }
                    }
                }

                HStack {
                    Text("إجمالي السجل: \(filteredHistory.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)

                    Spacer()

                    if !filteredHistory.isEmpty {
                        Button {
                            store.copyAllHistory(filteredHistory)
                            showLocalBanner("تم نسخ \(filteredHistory.count) كود")
                        } label: {
                            Label("نسخ الكل", systemImage: "doc.on.doc")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.accentColor)
                        }
                    }
                }
                .padding(.horizontal, 4)

                if filteredHistory.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        Text("لا توجد نتائج مطابقة")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredHistory) { entry in
                            historyCard(entry)
                        }
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 60)
        }
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    isSelected
                        ? Color.accentColor
                        : Color(.secondarySystemGroupedBackground)
                )
                .foregroundColor(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func historyCard(_ entry: CopiedHistoryItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: entry.sectionIcon)
                        .font(.caption2.weight(.bold))
                    Text(entry.sectionName)
                        .font(.caption.weight(.semibold))
                }
                .foregroundColor(entry.sectionColor.color)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(entry.sectionColor.color.opacity(0.12))
                .clipShape(Capsule())

                Spacer()

                Text(Self.dateFormatter.string(from: entry.copiedAt))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Text(entry.value)
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .foregroundColor(.primary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .leftToRight)
                .textSelection(.enabled)

            HStack(spacing: 8) {
                Button {
                    store.recopyFromHistory(entry)
                    showLocalBanner("تم نسخ الكود مرة أخرى")
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "doc.on.doc.fill")
                            .font(.caption)
                        Text("نسخ")
                            .font(.caption.weight(.bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(entry.sectionColor.color)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        store.restoreFromHistory(entry)
                    }
                    showLocalBanner("تمت استعادة الكود للقائمة")
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.caption.weight(.bold))
                        Text("استعادة للقائمة")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundColor(.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                .buttonStyle(.plain)

                Spacer()

                Button(role: .destructive) {
                    withAnimation {
                        store.deleteHistoryItem(entry)
                    }
                } label: {
                    Image(systemName: "trash")
                        .font(.subheadline)
                        .foregroundColor(.red.opacity(0.8))
                        .padding(7)
                        .background(Color.red.opacity(0.08))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(.separator).opacity(0.22), lineWidth: 1)
        )
    }

    private func showLocalBanner(_ text: String) {
        bannerTask?.cancel()
        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
            localBanner = text
        }
        bannerTask = Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.2)) {
                    localBanner = nil
                }
            }
        }
    }
}
