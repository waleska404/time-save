import ManagedSettings
import ManagedSettingsUI
import UIKit

/// The system draws this screen: only its icon, texts, colors and buttons can change.
final class BlockScreenExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        make(name: application.localizedDisplayName)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        make(name: application.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        make(name: webDomain.domain)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        make(name: webDomain.domain)
    }

    private func make(name: String?) -> ShieldConfiguration {
        let title = name.map { String(localized: "\($0) is blocked") } ?? String(localized: "This app is blocked")
        return ShieldConfiguration(
            backgroundColor: UIColor(Theme.background),
            icon: UIImage(systemName: "lock.circle.fill")?.withTintColor(UIColor(Theme.accent), renderingMode: .alwaysOriginal),
            title: .init(text: title, color: UIColor(Theme.ink)),
            primaryButtonLabel: .init(text: String(localized: "Close"), color: .white),
            primaryButtonBackgroundColor: UIColor(Theme.accent)
        )
    }
}
