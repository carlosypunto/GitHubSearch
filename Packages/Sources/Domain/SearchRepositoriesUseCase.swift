import Foundation

/// Searches repositories after normalizing the query.
/// Normalization lives only here: lower layers (cache, remote) receive the normalized query.
public struct SearchRepositoriesUseCase: Sendable {
    private let repository: any RepositorySearching

    public init(repository: any RepositorySearching) {
        self.repository = repository
    }

    // MARK: - Search

    public func execute(query: String) async throws(RepositorySearchError) -> [Repository] {
        let normalizedQuery = Self.normalize(query)
        guard !normalizedQuery.isEmpty else { return [] }
        return try await repository.search(query: normalizedQuery)
    }

    // MARK: - Normalization

    private static func normalize(_ query: String) -> String {
        query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
