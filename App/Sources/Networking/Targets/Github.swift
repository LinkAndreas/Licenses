//  Copyright © 2021 Andreas Link. All rights reserved.

import Aphrodite
import Foundation

enum Github: NetworkTarget {
    case license(name: String, author: String, reference: String?)
}

extension Github {
    var baseUrl: String { "https://api.github.com" }

    var requestTimeoutInterval: TimeInterval { 30 }

    var scope: [NetworkPluginTargetScope] { [.universal, .github] }

    var path: String {
        switch self {
        case let .license(name, author, _):
            return "/repos/\(author)/\(name)/license"
        }
    }

    var method: HttpMethod {
        switch self {
        case .license:
            return .get
        }
    }

    var requestType: HttpRequestType {
        switch self {
        case .license(_, _, nil):
            return .plainRequest

        case let .license(_, _, reference?):
            return .requestWithParameters(
                parameters: ["ref": reference],
                encoding: URLParameterEncoding(destination: .queryString)
            )
        }
    }
}
