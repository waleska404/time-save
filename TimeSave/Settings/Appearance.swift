import SwiftUI

enum Appearance: String, CaseIterable {
    case automatic, light, dark

    var name: LocalizedStringKey {
        switch self {
        case .automatic: "Automatic"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .automatic: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

extension Store {
    var appearance: Appearance {
        get { string(.appearance).flatMap(Appearance.init) ?? .automatic }
        nonmutating set { set(newValue.rawValue, .appearance) }
    }
}
