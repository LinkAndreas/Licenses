//  Copyright © 2021 Andreas Link. All rights reserved.

import Foundation

struct CSVRowFactory {
    func makeRows(from repositories: [GithubRepository]) -> [[String]] {
        [makeHeaderRow()] + repositories.map(makeRow(from:))
    }
}

extension CSVRowFactory {
    private func makeHeaderRow() -> [String] {
        [
            L10n.Csv.Header.Name.title,
            L10n.Csv.Header.Version.title,
            L10n.Csv.Header.PackageManager.title,
            L10n.Csv.Header.Author.title,
            L10n.Csv.Header.LicenseUrl.title,
            L10n.Csv.Header.LicenseName.title,
            L10n.Csv.Header.LicenseContent.title,
            L10n.Csv.Header.LicenseSource.title
        ]
    }

    private func makeRow(from repository: GithubRepository) -> [String] {
        normalize(
            row: [
                repository.name,
                repository.version,
                repository.packageManager.rawValue,
                repository.author ?? "",
                repository.license?.downloadURL ?? "",
                repository.license?.license?.name ?? "",
                repository.license?.decodedContent ?? "",
                repository.license.map(makeSource(of:)) ?? ""
            ]
        )
    }

    private func makeSource(of license: GithubLicense) -> String {
        license.isFromDefaultBranch
            ? L10n.Csv.LicenseSource.defaultBranch
            : L10n.Csv.LicenseSource.resolvedVersion
    }

    private func normalize(row: [String]) -> [String] {
        row.map { string in
            let specialCharacters: CharacterSet = .init(charactersIn: "\",\r\n")
            guard string.rangeOfCharacter(from: specialCharacters) != nil else { return string }

            let doubleQuotesEscapedString: String = string.replacingOccurrences(of: "\"", with: "\"\"")
            return "\("\"")\(doubleQuotesEscapedString)\("\"")"
        }
    }
}
