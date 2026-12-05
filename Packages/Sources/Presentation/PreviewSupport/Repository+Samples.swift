#if DEBUG

import Domain
import Foundation

extension Repository {
    static func sample(
        id: Int = 1,
        name: String = "swift",
        owner: String = "swiftlang",
        description: String? = "The Swift Programming Language",
        stars: Int = 70_587,
        language: String? = "C++"
    ) -> Repository {
        Repository(
            id: id,
            name: name,
            owner: Owner(
                login: owner,
                avatarURL: URL(string: "https://avatars.githubusercontent.com/u/42816656?v=4")!
            ),
            description: description,
            stars: stars,
            forks: 10_913,
            openIssues: 9_602,
            language: language,
            updatedAt: Date(timeIntervalSince1970: 1_795_199_000),
            url: URL(string: "https://github.com/\(owner)/\(name)")!
        )
    }

    static let samples: [Repository] = [
        .sample(),
        .sample(id: 2, name: "swift-format", description: "Formatting technology for Swift source code", stars: 2_712, language: "Swift"),
        .sample(id: 3, name: "hello-world", owner: "octocat", description: nil, stars: 3, language: nil),
    ]
}

#endif
