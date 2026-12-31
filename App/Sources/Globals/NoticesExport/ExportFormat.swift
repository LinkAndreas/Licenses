//  Copyright © 2026 Andreas Link. All rights reserved.

import UniformTypeIdentifiers

enum ExportFormat: String, CaseIterable {
    case csv
    case settingsBundle
    case markdown

    /// Whether the file is meant to be published along with an app, and only contains libraries with a license text.
    var isNotice: Bool { self != .csv }

    var title: String {
        switch self {
        case .csv:
            return L10n.Panel.Save.Format.Csv.title

        case .settingsBundle:
            return L10n.Panel.Save.Format.SettingsBundle.title

        case .markdown:
            return L10n.Panel.Save.Format.Markdown.title
        }
    }

    var hint: String {
        switch self {
        case .csv:
            return L10n.Panel.Save.Format.Csv.hint

        case .settingsBundle:
            return L10n.Panel.Save.Format.SettingsBundle.hint

        case .markdown:
            return L10n.Panel.Save.Format.Markdown.hint
        }
    }

    var fileName: String {
        switch self {
        case .csv:
            return L10n.Panel.Save.filename

        case .settingsBundle:
            // The name that Root.plist refers to, hence the same in all languages.
            return "Acknowledgements.plist"

        case .markdown:
            return "THIRD_PARTY_NOTICES.md"
        }
    }

    var contentType: UTType {
        switch self {
        case .csv:
            return .commaSeparatedText

        case .settingsBundle:
            return .propertyList

        case .markdown:
            return UTType(filenameExtension: "md", conformingTo: .text) ?? .plainText
        }
    }
}
