//  Copyright © 2021 Andreas Link. All rights reserved.

import Foundation

enum GithubRequestStatusFactory {
    static func make(from response: HTTPURLResponse) -> GithubRequestStatus? {
        guard
            let limitString: String = response.value(forHTTPHeaderField: "X-RateLimit-Limit"),
            let remainingString: String = response.value(forHTTPHeaderField: "X-RateLimit-Remaining"),
            let resetIntervalString: String = response.value(forHTTPHeaderField: "X-RateLimit-Reset"),
            let limit: Int = Int(limitString),
            let remaining: Int = Int(remainingString),
            let resetInterval: TimeInterval = TimeInterval(resetIntervalString)
        else {
            return nil
        }

        return .init(limit: limit, remaining: remaining, resetInterval: resetInterval)
    }
}
