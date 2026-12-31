//  Copyright © 2021 Andreas Link. All rights reserved.

struct Defaults: SettingsSynchronousDataSource {
    static let shared: Self = .init()

    @Storage(key: "isAutomaticFetchEnabled", defaultValue: true) var isAutomaticFetchEnabled: Bool
    @Storage(key: "isOnboardingCompleted", defaultValue: false) var isOnboardingCompleted: Bool

    @Storage(key: "exportFormat", defaultValue: ExportFormat.csv.rawValue) private var exportFormatName: String

    /// The format of the last export.
    var exportFormat: ExportFormat {
        get { ExportFormat(rawValue: exportFormatName) ?? .csv }
        nonmutating set { exportFormatName = newValue.rawValue }
    }

    var token: String {
        get { TokenStore.shared.token }
        set { TokenStore.shared.token = newValue }
    }
}
