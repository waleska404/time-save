@preconcurrency import FamilyControls
import Foundation
@preconcurrency import ManagedSettings

enum CategoryKind: String, Codable, CaseIterable, Sendable {
    case distracting, productive, neutral

    var name: String {
        switch self {
        case .distracting: String(localized: "Distraction")
        case .productive: String(localized: "Productive")
        case .neutral: String(localized: "Neutral")
        }
    }
}

/// Built-in categories keep a stable identity so their names follow the device language.
enum BuiltInCategory: String, Codable, CaseIterable, Sendable {
    case social, entertainment, communication, productivity, learning, other

    var name: String {
        switch self {
        case .social: String(localized: "Social")
        case .entertainment: String(localized: "Entertainment")
        case .communication: String(localized: "Communication")
        case .productivity: String(localized: "Productivity")
        case .learning: String(localized: "Learning")
        case .other: String(localized: "Other")
        }
    }

    var kind: CategoryKind {
        switch self {
        case .social, .entertainment: .distracting
        case .productivity, .learning: .productive
        case .communication, .other: .neutral
        }
    }
}

struct UsageCategory: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var builtIn: BuiltInCategory?
    var customName: String?
    var colorIndex: Int
    var kind: CategoryKind
    var countsInTotal = true
    var selection = FamilyActivitySelection()

    var name: String { customName ?? builtIn?.name ?? "" }
    var isOther: Bool { builtIn == .other }
    var appCount: Int { selection.applicationTokens.count + selection.categoryTokens.count }

    static let defaults: [UsageCategory] = BuiltInCategory.allCases.enumerated().map { index, item in
        UsageCategory(id: item.rawValue, builtIn: item, colorIndex: index, kind: item.kind)
    }
}

extension [UsageCategory] {
    /// Every app belongs to exactly one category: an app picked individually wins over
    /// a whole Apple category, and anything unassigned falls into "Other".
    func owner(of app: ApplicationToken?, in appleCategory: ActivityCategoryToken?) -> UsageCategory? {
        if let app, let match = first(where: { $0.selection.applicationTokens.contains(app) }) {
            return match
        }
        if let appleCategory, let match = first(where: { $0.selection.categoryTokens.contains(appleCategory) }) {
            return match
        }
        return first(where: \.isOther)
    }

    /// Stores a new selection and removes the same apps from every other category.
    mutating func assign(_ selection: FamilyActivitySelection, to id: UsageCategory.ID) {
        for index in indices {
            if self[index].id == id {
                self[index].selection = selection
            } else {
                self[index].selection.applicationTokens.subtract(selection.applicationTokens)
                self[index].selection.categoryTokens.subtract(selection.categoryTokens)
            }
        }
    }
}
