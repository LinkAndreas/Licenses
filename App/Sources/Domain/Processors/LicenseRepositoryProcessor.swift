//  Copyright © 2021 Andreas Link. All rights reserved.

import Combine
import Foundation

struct LicenseRepositoryProcessor: RepositoryProcessor {
    func process(repository: GithubRepository) -> AnyPublisher<GithubRepository, Never> {
        guard
            repository.license == nil,
            let (name, author) = GithubRepositoryUrlDecoder.decode(repositoryURL: repository.url)
        else {
            return Just<GithubRepository>(repository)
                .eraseToAnyPublisher()
        }

        return license(name: name, author: author, reference: repository.reference)
            .receive(on: RunLoop.main)
            .map { license in
                let modifiedRepository: GithubRepository = repository
                modifiedRepository.license = license
                return modifiedRepository
            }
            .catch { _ in Just<GithubRepository>(repository) }
            .eraseToAnyPublisher()
    }

    /// Falls back to the default branch if the resolved version is gone or doesn't contain a license.
    private func license(
        name: String,
        author: String,
        reference: String?
    ) -> AnyPublisher<GithubLicense, DomainError> {
        API.requestMappedModel(
            Github.license(name: name, author: author, reference: reference),
            mapper: { (entity: GithubLicenseEntity) -> GithubLicense in
                var license: GithubLicense = GithubLicenseModelMapper.map(from: entity)
                license.isFromDefaultBranch = reference == nil
                return license
            }
        )
        .catch { error -> AnyPublisher<GithubLicense, DomainError> in
            guard case .notFound = error, reference != nil else {
                return Fail(error: error).eraseToAnyPublisher()
            }

            return license(name: name, author: author, reference: nil)
        }
        .eraseToAnyPublisher()
    }
}
