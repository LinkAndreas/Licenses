//  Copyright © 2021 Andreas Link. All rights reserved.

struct GithubLicense {
    var name: String?
    var path: String?
    var sha: String?
    var size: Int?
    var url: String?
    var htmlURL: String?
    var gitURL: String?
    var downloadURL: String?
    var type: String?
    var decodedContent: String?
    var links: Links?
    var license: License?
    /// Whether the license is not the one of the resolved version, but of the current default branch.
    var isFromDefaultBranch: Bool = false
}
