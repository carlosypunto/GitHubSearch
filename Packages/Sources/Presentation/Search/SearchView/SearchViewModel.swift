import Domain
import Foundation
import Observation

@MainActor
@Observable
public final class SearchViewModel {

    // MARK: - State

    public enum State: Equatable {
        case idle
        case loading
        case loaded([Repository])
        case empty
        case error(RepositorySearchError)
    }

    public private(set) var state: State = .idle

    // MARK: - Dependencies

    @ObservationIgnored private let useCase: SearchRepositoriesUseCase
    @ObservationIgnored private let debounce: Duration

    // MARK: - Search Task

    @ObservationIgnored private var lastQuery: String?
    @ObservationIgnored private(set) var searchTask: Task<Void, Never>?

    public init(useCase: SearchRepositoriesUseCase, debounce: Duration = .milliseconds(300)) {
        self.useCase = useCase
        self.debounce = debounce
    }

    deinit {
        searchTask?.cancel()
    }

    // MARK: - Actions

    public func search(_ query: String) {
        // Query normalization stays in Domain. This only compares normalized queries.
        let normalizedQuery = SearchRepositoriesUseCase.normalize(query)
        guard !normalizedQuery.isEmpty else {
            searchTask?.cancel()
            searchTask = nil
            lastQuery = nil
            state = .idle
            return
        }
        // An equivalent query that is still running or already shown needs no new search.
        // After an error it must search again.
        if normalizedQuery == lastQuery, isLoadingOrShowingResults {
            return
        }
        startSearch(normalizedQuery, after: debounce)
    }

    /// Repeats the last query right away: the user already stopped typing.
    public func retry() {
        guard let lastQuery else { return }
        startSearch(lastQuery, after: .zero)
    }

    // MARK: - Private

    private var isLoadingOrShowingResults: Bool {
        switch state {
        case .loading, .loaded, .empty: true
        case .idle, .error: false
        }
    }

    private func startSearch(_ query: String, after delay: Duration) {
        searchTask?.cancel()
        lastQuery = query
        state = .loading

        searchTask = Task { [weak self, useCase] in
            do {
                try await Task.sleep(for: delay)
            } catch {
                return // Replaced by a newer query during the debounce.
            }

            let result: Result<[Repository], RepositorySearchError>
            do throws(RepositorySearchError) {
                result = .success(try await useCase.execute(query: query))
            } catch {
                result = .failure(error)
            }

            guard let self, !Task.isCancelled else { return }
            self.apply(result)
        }
    }

    private func apply(_ result: Result<[Repository], RepositorySearchError>) {
        switch result {
        case .success(let repositories):
            state = repositories.isEmpty ? .empty : .loaded(repositories)
        case .failure(.cancelled):
            return
        case .failure(let error):
            state = .error(error)
        }
    }
}
