//  Copyright © 2021 Andreas Link. All rights reserved.

import Combine
import Foundation

struct SwiftPmManifestDecodingStrategy: ManifestDecodingStrategy {
    func decode(content: String) -> AnyPublisher<GithubRepository, Never> {
        guard
            let data = content.data(using: .utf8),
            let resolvedPackages = try? JSONDecoder().decode(ResolvedPackagesEntity.self, from: data)
        else {
            return Empty<GithubRepository, Never>().eraseToAnyPublisher()
        }

        return resolvedPackages
            .pins
            .map(makeRepository(from:))
            .publisher
            .eraseToAnyPublisher()
    }
}

extension SwiftPmManifestDecodingStrategy {
    private func makeRepository(from package: PinEntity) -> GithubRepository {
        guard let components = GithubRepositoryUrlDecoder.components(from: package.location) else {
            // Packages from a registry or a local folder have no repository to look up, but still belong in the list.
            return .init(packageManager: .swiftPm, name: package.name, version: package.state.displayVersion)
        }

        return .init(
            packageManager: .swiftPm,
            name: components.name,
            version: package.state.displayVersion,
            author: components.author,
            url: components.url,
            reference: package.state.reference
        )
    }
}
