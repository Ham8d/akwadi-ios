import Foundation
import SwiftUI
import UIKit

@MainActor
final class AkwadiStore: ObservableObject {
    @Published private(set) var sections: [CodeSection] = []
    @Published var selectedSectionId: UUID
    @Published private(set) var totalCopiedCount: Int = 0
    @Published private(set) var copiedHistory: [CopiedHistoryItem] = []
    @Published private(set) var lastRemoved: RemovedCode?
    @Published var toastMessage: String?

    private let storageKey = "akwadi_persisted_state_v1"
    private var toastDismissTask: Task<Void, Never>?

    init() {
        let defaultSection = CodeSection(
            name: "عام",
            icon: "folder.fill",
            color: .indigo
        )
        self.sections = [defaultSection]
        self.selectedSectionId = defaultSection.id
        load()
    }

    var activeSection: CodeSection {
        if let found = sections.first(where: { $0.id == selectedSectionId }) {
            return found
        }
        return sections[0]
    }

    var totalRemainingCount: Int {
        sections.reduce(0) { $0 + $1.items.count }
    }

    static func parseLines(from rawText: String) -> [String] {
        rawText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    // MARK: - Section Management

    @discardableResult
    func addSection(name: String, icon: String, color: SectionColor) -> CodeSection {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "قسم جديد" : trimmed
        let newSection = CodeSection(name: finalName, icon: icon, color: color)
        sections.append(newSection)
        selectedSectionId = newSection.id
        save()
        showToast(message: "تم إنشاء قسم «\(finalName)»", allowUndo: false)
        return newSection
    }

    func updateSection(id: UUID, name: String, icon: String, color: SectionColor) {
        guard let index = sections.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        sections[index].name = trimmed
        sections[index].icon = icon
        sections[index].color = color
        save()
        showToast(message: "تم تحديث القسم", allowUndo: false)
    }

    func deleteSection(id: UUID) {
        guard let index = sections.firstIndex(where: { $0.id == id }) else { return }
        let removedName = sections[index].name
        sections.remove(at: index)

        if lastRemoved?.sectionId == id {
            lastRemoved = nil
        }

        if sections.isEmpty {
            let fallback = CodeSection(name: "عام", icon: "folder.fill", color: .indigo)
            sections = [fallback]
            selectedSectionId = fallback.id
        } else if selectedSectionId == id {
            let nextIndex = min(index, sections.count - 1)
            selectedSectionId = sections[nextIndex].id
        }

        save()
        showToast(message: "تم حذف قسم «\(removedName)»", allowUndo: false)
    }

    func moveSections(from source: IndexSet, to destination: Int) {
        sections.move(fromOffsets: source, toOffset: destination)
        save()
    }

    func clearSection(id: UUID) {
        guard let index = sections.firstIndex(where: { $0.id == id }) else { return }
        sections[index].items.removeAll()
        if lastRemoved?.sectionId == id {
            lastRemoved = nil
        }
        save()
        showToast(message: "تم مسح أكواد «\(sections[index].name)»", allowUndo: false)
    }

    // MARK: - Code Operations

    @discardableResult
    func addCodes(from rawText: String, to sectionId: UUID, skipDuplicates: Bool) -> Int {
        guard let sectionIndex = sections.firstIndex(where: { $0.id == sectionId }) else {
            return 0
        }

        var parsed = Self.parseLines(from: rawText)
        guard !parsed.isEmpty else { return 0 }

        if skipDuplicates {
            var existing = Set(sections[sectionIndex].items.map { $0.value })
            parsed = parsed.filter { code in
                if existing.contains(code) {
                    return false
                }
                existing.insert(code)
                return true
            }
        }

        guard !parsed.isEmpty else {
            showToast(message: "جميع الأكواد مكررة بالفعل", allowUndo: false)
            return 0
        }

        let newItems = parsed.map { CodeItem(value: $0) }
        sections[sectionIndex].items.append(contentsOf: newItems)
        selectedSectionId = sectionId
        save()

        let sectionName = sections[sectionIndex].name
        showToast(message: "تمت إضافة \(parsed.count) كود إلى «\(sectionName)»", allowUndo: false)
        return parsed.count
    }

    func copyAndDelete(_ item: CodeItem, in sectionId: UUID) {
        guard let sectionIndex = sections.firstIndex(where: { $0.id == sectionId }),
              let itemIndex = sections[sectionIndex].items.firstIndex(of: item) else {
            return
        }

        let section = sections[sectionIndex]
        UIPasteboard.general.string = item.value

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)

        sections[sectionIndex].items.remove(at: itemIndex)
        totalCopiedCount += 1

        let historyEntry = CopiedHistoryItem(
            value: item.value,
            sectionId: section.id,
            sectionName: section.name,
            sectionIcon: section.icon,
            sectionColor: section.color
        )
        copiedHistory.insert(historyEntry, at: 0)
        save()

        lastRemoved = RemovedCode(
            item: item,
            sectionId: sectionId,
            index: itemIndex,
            historyItemId: historyEntry.id
        )
        showToast(message: "تم النسخ والحفظ في السجل", allowUndo: true)
    }

    func copyOnly(_ item: CodeItem, in sectionId: UUID) {
        UIPasteboard.general.string = item.value

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()

        totalCopiedCount += 1
        if let section = sections.first(where: { $0.id == sectionId }) {
            let historyEntry = CopiedHistoryItem(
                value: item.value,
                sectionId: section.id,
                sectionName: section.name,
                sectionIcon: section.icon,
                sectionColor: section.color
            )
            copiedHistory.insert(historyEntry, at: 0)
        }
        save()
        showToast(message: "تم نسخ الكود بدون حذف", allowUndo: false)
    }

    func deleteOnly(_ item: CodeItem, in sectionId: UUID) {
        guard let sectionIndex = sections.firstIndex(where: { $0.id == sectionId }),
              let itemIndex = sections[sectionIndex].items.firstIndex(of: item) else {
            return
        }

        sections[sectionIndex].items.remove(at: itemIndex)
        save()

        lastRemoved = RemovedCode(
            item: item,
            sectionId: sectionId,
            index: itemIndex,
            historyItemId: nil
        )
        showToast(message: "تم حذف الكود", allowUndo: true)
    }

    func moveCode(_ item: CodeItem, from sourceId: UUID, to targetId: UUID) {
        guard sourceId != targetId,
              let sourceIndex = sections.firstIndex(where: { $0.id == sourceId }),
              let targetIndex = sections.firstIndex(where: { $0.id == targetId }),
              let itemIndex = sections[sourceIndex].items.firstIndex(of: item) else {
            return
        }

        let moved = sections[sourceIndex].items.remove(at: itemIndex)
        sections[targetIndex].items.append(moved)
        save()

        let targetName = sections[targetIndex].name
        showToast(message: "تم النقل إلى «\(targetName)»", allowUndo: false)
    }

    func undoLastDelete() {
        guard let removed = lastRemoved,
              let sectionIndex = sections.firstIndex(where: { $0.id == removed.sectionId }) else {
            return
        }

        let safeIndex = min(removed.index, sections[sectionIndex].items.count)
        sections[sectionIndex].items.insert(removed.item, at: safeIndex)

        if let historyId = removed.historyItemId,
           let historyIndex = copiedHistory.firstIndex(where: { $0.id == historyId }) {
            copiedHistory.remove(at: historyIndex)
            totalCopiedCount = max(0, totalCopiedCount - 1)
        }

        selectedSectionId = removed.sectionId
        save()

        lastRemoved = nil
        dismissToast()

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    // MARK: - Copied History Operations

    func recopyFromHistory(_ entry: CopiedHistoryItem) {
        UIPasteboard.general.string = entry.value

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()

        showToast(message: "تم نسخ الكود مرة أخرى", allowUndo: false)
    }

    func copyAllHistory(_ entries: [CopiedHistoryItem]) {
        guard !entries.isEmpty else { return }
        let combined = entries.map { $0.value }.joined(separator: "\n")
        UIPasteboard.general.string = combined

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)

        showToast(message: "تم نسخ \(entries.count) كود من السجل", allowUndo: false)
    }

    func restoreFromHistory(_ entry: CopiedHistoryItem) {
        let targetIndex: Int
        if let originalIndex = sections.firstIndex(where: { $0.id == entry.sectionId }) {
            targetIndex = originalIndex
        } else if let activeIndex = sections.firstIndex(where: { $0.id == selectedSectionId }) {
            targetIndex = activeIndex
        } else {
            targetIndex = 0
        }

        sections[targetIndex].items.insert(CodeItem(value: entry.value), at: 0)
        if let historyIndex = copiedHistory.firstIndex(of: entry) {
            copiedHistory.remove(at: historyIndex)
        }
        selectedSectionId = sections[targetIndex].id
        save()

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()

        showToast(message: "تمت الاستعادة إلى «\(sections[targetIndex].name)»", allowUndo: false)
    }

    func deleteHistoryItem(_ entry: CopiedHistoryItem) {
        guard let index = copiedHistory.firstIndex(of: entry) else { return }
        copiedHistory.remove(at: index)
        save()
    }

    func clearHistory() {
        copiedHistory.removeAll()
        save()
        showToast(message: "تم مسح سجل المنسوخات", allowUndo: false)
    }

    // MARK: - Toast & Persistence

    private func showToast(message: String, allowUndo: Bool) {
        toastDismissTask?.cancel()
        if !allowUndo {
            lastRemoved = nil
        }

        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            toastMessage = message
        }

        toastDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard !Task.isCancelled else { return }
            self?.dismissToast()
        }
    }

    func dismissToast() {
        toastDismissTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) {
            toastMessage = nil
        }
    }

    private func save() {
        let state = PersistedState(
            sections: sections,
            selectedSectionId: selectedSectionId,
            totalCopiedCount: totalCopiedCount,
            copiedHistory: copiedHistory
        )
        guard let data = try? JSONEncoder().encode(state) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode(PersistedState.self, from: data),
              !decoded.sections.isEmpty else {
            return
        }
        sections = decoded.sections
        totalCopiedCount = decoded.totalCopiedCount
        copiedHistory = decoded.copiedHistory
        if let savedId = decoded.selectedSectionId,
           sections.contains(where: { $0.id == savedId }) {
            selectedSectionId = savedId
        } else {
            selectedSectionId = sections[0].id
        }
    }
}
