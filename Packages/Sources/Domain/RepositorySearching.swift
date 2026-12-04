public protocol RepositorySearching: Sendable {
    func search(query: String) async throws(RepositorySearchError) -> [Repository]
}
