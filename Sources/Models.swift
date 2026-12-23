import Foundation
import SwiftUI

struct CodeItem: Identifiable, Codable, Equatable {
    let id: UUID
    let value: String
    let createdAt: Date

    init(id: UUID = UUID(), value: String, createdAt: Date = Date()) {
        self.id = id
        self.value = value
        self.createdAt = createdAt
    }
}

enum SectionColor: String, CaseIterable, Codable, Identifiable {
    case indigo
    case purple
    case blue
    case teal
    case green
    case orange
    case pink
    case red

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .indigo:
            return Color(red: 0.39, green: 0.28, blue: 0.96)
        case .purple:
            return Color(red: 0.58, green: 0.24, blue: 0.93)
        case .blue:
            return Color(red: 0.15, green: 0.49, blue: 0.97)
        case .teal:
            return Color(red: 0.05, green: 0.65, blue: 0.66)
        case .green:
            return Color(red: 0.13, green: 0.68, blue: 0.38)
        case .orange:
            return Color(red: 0.96, green: 0.49, blue: 0.12)
        case .pink:
            return Color(red: 0.91, green: 0.25, blue: 0.54)
        case .red:
            return Color(red: 0.90, green: 0.24, blue: 0.27)
        }
    }

    var label: String {
        switch self {
        case .indigo: return "نيلي"
        case .purple: return "بنفسجي"
        case .blue: return "أزرق"
        case .teal: return "فيروزي"
        case .green: return "أخضر"
        case .orange: return "برتقالي"
        case .pink: return "وردي"
        case .red: return "أحمر"
        }
    }
}

struct CodeSection: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var icon: String
    var color: SectionColor
    var items: [CodeItem]
    let createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        icon: String = "folder.fill",
        color: SectionColor = .indigo,
        items: [CodeItem] = [],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.color = color
        self.items = items
        self.createdAt = createdAt
    }

    static let availableIcons: [String] = [
        "folder.fill",
        "tag.fill",
        "creditcard.fill",
        "gamecontroller.fill",
        "gift.fill",
        "key.fill",
        "star.fill",
        "bolt.fill",
        "ticket.fill",
        "cart.fill",
        "lock.fill",
        "flame.fill"
    ]

    static let suggestedNames: [String] = [
        "أكواد شحن",
        "خصومات",
        "ألعاب",
        "اشتراكات",
        "حسابات",
        "شخصي"
    ]
}

struct RemovedCode: Equatable {
    let item: CodeItem
    let sectionId: UUID
    let index: Int
}

struct PersistedState: Codable {
    var sections: [CodeSection]
    var selectedSectionId: UUID?
    var totalCopiedCount: Int
}
