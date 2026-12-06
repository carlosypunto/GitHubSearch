#if DEBUG

import Domain
import Foundation

/// Offline `RepositorySearching` for UI tests. Replaces only the network: the cache, the use case
/// and the view model stay the real ones.
struct UITestRepositorySearch: RepositorySearching {

    // MARK: - RepositorySearching

    func search(query: String) async throws(RepositorySearchError) -> [Repository] {
        Self.repositories.filter { $0.fullName.lowercased().contains(query) }
    }

    // MARK: - Fixtures

    private static let repositories: [Repository] = [
        repository(
            id: 1,
            owner: "swiftlang",
            name: "swift",
            description: "The Swift Programming Language",
            stars: 70_587,
            language: "C++"
        ),
        repository(
            id: 2,
            owner: "swiftlang",
            name: "swift-format",
            description: "Formatting technology for Swift source code",
            stars: 2_712,
            language: "Swift"
        ),
        repository(
            id: 3,
            owner: "octocat",
            name: "hello-world",
            description: nil,
            stars: 3,
            language: nil
        ),
    ]

    private static func repository(
        id: Int,
        owner: String,
        name: String,
        description: String?,
        stars: Int,
        language: String?
    ) -> Repository {
        Repository(
            id: id,
            name: name,
            owner: Repository.Owner(
                login: owner,
                avatarURL: URL(string: "https://avatars.githubusercontent.com/u/\(id)")!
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
}

#endif
