//  Copyright © 2021 Andreas Link. All rights reserved.

import SwiftUI

@main
struct LicensesApp: App {
    // swiftlint:disable:next weak_delegate
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate: AppDelegate

    var body: some Scene {
        WindowGroup {
            WindowContentContainerView()
                .frame(
                    minWidth: 1_000,
                    idealWidth: 1_200,
                    minHeight: 650,
                    idealHeight: 800,
                    alignment: .center
                )
        }.commands {
            CommandGroup(after: .help) {
                linkButton(title: L10n.Website.title, url: L10n.Website.url)
                linkButton(title: L10n.PrivacyPolicy.title, url: L10n.PrivacyPolicy.url)
                linkButton(title: L10n.LegalNotice.title, url: L10n.LegalNotice.url)
            }
        }

        Settings {
            SettingsContainerView()
        }
    }

    private func linkButton(title: String, url: String) -> some View {
        Button(title) {
            guard let url = URL(string: url) else { return }

            NSWorkspace.shared.open(url)
        }
    }
}
