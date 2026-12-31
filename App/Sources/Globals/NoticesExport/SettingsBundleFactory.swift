//  Copyright © 2026 Andreas Link. All rights reserved.

import Foundation

/// Creates a page for the Settings.bundle of an app, with one section per license text.
struct SettingsBundleFactory {
    func makePropertyList(from repositories: [GithubRepository]) throws -> Data {
        let sections: [[String: String]] = Notice.makeNotices(from: repositories).map { notice in
            [
                "Type": "PSGroupSpecifier",
                "Title": notice.names.joined(separator: ", "),
                "FooterText": notice.text
            ]
        }
        let page: [String: Any] = [
            "Title": L10n.Notices.title,
            "PreferenceSpecifiers": sections
        ]
        return try PropertyListSerialization.data(fromPropertyList: page, format: .xml, options: 0)
    }
}
