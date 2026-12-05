import Foundation
import Synchronization
import Domain

final class RepositorySearchingMock: RepositorySearching {
    private let result: Result<[Repository], RepositorySearchError>
    private let queries = Mutex<[String]>([])

    var receivedQueries: [String] { queries.withLock { $0 } }

    init(result: Result<[Repository], RepositorySearchError>) {
        self.result = result
    }

    func search(query: String) async throws(RepositorySearchError) -> [Repository] {
        queries.withLock { $0.append(query) }
        return try result.get()
    }
}

extension Repository {
    static func sample(id: Int = 1, name: String = "swift") -> Repository {
        Repository(
            id: id,
            name: name,
            owner: Owner(
                login: "swiftlang",
                avatarURL: URL(string: "https://avatars.githubusercontent.com/u/42816656?v=4")!
            ),
            description: "The Swift Programming Language",
            stars: 70_587,
            forks: 10_913,
            openIssues: 9_602,
            language: "C++",
            updatedAt: Date(timeIntervalSince1970: 1_795_199_000),
            url: URL(string: "https://github.com/swiftlang/\(name)")!
        )
    }
}
