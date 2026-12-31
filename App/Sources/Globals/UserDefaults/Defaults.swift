//  Copyright © 2021 Andreas Link. All rights reserved.

struct Defaults: SettingsSynchronousDataSource {
    static let shared: Self = .init()

    @Storage(key: "isAutomaticFetchEnabled", defaultValue: true) var isAutomaticFetchEnabled: Bool
    @Storage(key: "isOnboardingCompleted", defaultValue: false) var isOnboardingCompleted: Bool

    var token: String {
        get { TokenStore.shared.token }
        set { TokenStore.shared.token = newValue }
    }
}
