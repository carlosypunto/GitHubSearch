#if DEBUG

import Domain

struct PreviewRepositorySearch: RepositorySearching {
    func search(query: String) async throws(RepositorySearchError) -> [Repository] {
        do {
            try await Task.sleep(for: .milliseconds(500))
        } catch {
            throw .cancelled
        }
        return Repository.samples.filter { $0.fullName.contains(query) }
    }
}

#endif
