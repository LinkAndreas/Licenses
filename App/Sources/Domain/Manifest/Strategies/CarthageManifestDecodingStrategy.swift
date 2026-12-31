//  Copyright © 2021 Andreas Link. All rights reserved.

import Combine
import Foundation

struct CarthageManifestDecodingStrategy: ManifestDecodingStrategy {
    func decode(content: String) -> AnyPublisher<GithubRepository, Never> {
        let regex: NSRegularExpression = NSRegularExpression(RegexPatterns.carthage)
        let manifest: NSString = content as NSString
        let range: NSRange = .init(location: 0, length: manifest.length)

        return regex.matches(in: content, options: [], range: range)
            .publisher
            .compactMap { match in
                makeRepository(
                    origin: manifest.substring(with: match.range(at: 1)),
                    source: manifest.substring(with: match.range(at: 2)),
                    reference: manifest.substring(with: match.range(at: 3))
                )
            }
            .subscribe(on: DispatchQueue.global(qos: .userInitiated))
            .eraseToAnyPublisher()
    }
}

extension CarthageManifestDecodingStrategy {
    private func makeRepository(origin: String, source: String, reference: String) -> GithubRepository? {
        let version: String = makeVersion(from: reference)

        if origin == "binary" {
            // Binaries only refer to a specification file, e.g., `https://host/Name.json`.
            let fileName: String = source.components(separatedBy: "/").last ?? source
            return .init(packageManager: .carthage, name: fileName.removing(suffix: ".json"), version: version)
        }

        // `github` is followed by `author/name` or, for GitHub Enterprise, by the address of the repository.
        let isShortForm: Bool = origin == "github" && !source.contains("://")
        let address: String = isShortForm ? "https://github.com/\(source)" : source

        guard let components = GithubRepositoryUrlDecoder.components(from: address) else {
            let name: String = (source.components(separatedBy: "/").last ?? source).removing(suffix: ".git")
            return name.isEmpty ? nil : .init(packageManager: .carthage, name: name, version: version)
        }

        return .init(
            packageManager: .carthage,
            name: components.name,
            version: version,
            author: components.author,
            url: components.url,
            reference: reference
        )
    }

    private func makeVersion(from version: String) -> String {
        let isCommit: Bool = version.range(of: RegexPatterns.commit, options: .regularExpression) != nil

        return isCommit ? String(version.prefix(7)) : version
    }
}
