//  Copyright © 2021 Andreas Link. All rights reserved.

import Combine
import Foundation

struct CocoaPodsRepositoryProcessor: RepositoryProcessor {
    func process(repository: GithubRepository) -> AnyPublisher<GithubRepository, Never> {
        guard repository.packageManager == .cocoaPods, repository.url == nil else {
            return Just(repository).eraseToAnyPublisher()
        }

        return API.requestMappedModel(
            CocoaPodsTrunk.pod(name: repository.name, version: repository.version),
            mapper: TrunkResponseModelMapper.map
        )
        .flatMap(maxPublishers: .max(1)) { response -> AnyPublisher<PodSpecEntity?, DomainError> in
            guard let url = response?.dataURL else {
                return Just(nil).setFailureType(to: DomainError.self).eraseToAnyPublisher()
            }

            return API.requestMappedModel(
                Generic.data(url: url),
                mapper: { (entity: PodSpecEntity) in entity }
            )
        }
        .map { podSpec in
            guard
                let source = podSpec?.source,
                let repositoryUrl = source.git,
                let components = GithubRepositoryUrlDecoder.components(from: repositoryUrl)
            else { return repository }

            // Keep the name of the pod, since several pods may share a repository (e.g., firebase-ios-sdk).
            let modifiedRepository: GithubRepository = repository
            modifiedRepository.url = components.url
            modifiedRepository.author = components.author
            modifiedRepository.reference = source.reference
            return modifiedRepository
        }
        .catch { _ in Just<GithubRepository>(repository) }
        .eraseToAnyPublisher()
    }
}
