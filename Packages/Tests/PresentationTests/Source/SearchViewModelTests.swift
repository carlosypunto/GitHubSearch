import Domain
import Testing
@testable import Presentation

@MainActor
@Suite("SearchViewModel - searching")
struct SearchViewModelTests {

    // MARK: - Results

    @Test("Shows loading as soon as a search starts")
    func showsLoadingWhenSearchStarts() async {
        let stub = RepositorySearchingStub { _, _ in [.sample()] }
        let sut = makeSUT(stub)

        sut.search("swift")

        #expect(sut.state == .loading)
        await sut.searchTask?.value
    }

    @Test("Shows the results")
    func showsResults() async {
        let stub = RepositorySearchingStub { _, _ in Repository.samples }
        let sut = makeSUT(stub)

        sut.search("swift")
        await sut.searchTask?.value

        #expect(sut.state == .loaded(Repository.samples))
    }

    @Test("Shows empty when there are no results")
    func showsEmptyWhenNoResults() async {
        let stub = RepositorySearchingStub { _, _ in [] }
        let sut = makeSUT(stub)

        sut.search("zzzz")
        await sut.searchTask?.value

        #expect(sut.state == .empty)
    }

    // MARK: - Cancellation

    @Test("Shows only the results of the latest search")
    func showsOnlyLatestSearchResults() async {
        let slowResult = Repository.sample(id: 1, name: "slow")
        let fastResult = Repository.sample(id: 2, name: "fast")
        // The slow search ignores cancellation and answers after the fast one.
        let stub = RepositorySearchingStub { query, _ in
            guard query == "slow" else { return [fastResult] }
            await RepositorySearchingStub.uncancellableDelay(.milliseconds(100))
            return [slowResult]
        }
        let sut = makeSUT(stub)

        sut.search("slow")
        let slowTask = sut.searchTask
        await stub.waitForNextSearch()
        sut.search("fast")
        await sut.searchTask?.value

        #expect(sut.state == .loaded([fastResult]))

        await slowTask?.value

        #expect(sut.state == .loaded([fastResult]))
    }

    @Test("Skips a query replaced during the debounce")
    func skipsQueryReplacedDuringDebounce() async {
        let stub = RepositorySearchingStub { _, _ in [.sample()] }
        let sut = makeSUT(stub, debounce: .milliseconds(50))

        sut.search("sw")
        sut.search("swift")
        await sut.searchTask?.value

        #expect(stub.receivedQueries == ["swift"])
    }

    @Test("Cancels the running search when the query is cleared")
    func cancelsRunningSearchWhenQueryIsCleared() async {
        let stub = RepositorySearchingStub { _, _ in
            await RepositorySearchingStub.uncancellableDelay(.milliseconds(100))
            return [.sample()]
        }
        let sut = makeSUT(stub)

        sut.search("swift")
        let runningTask = sut.searchTask
        await stub.waitForNextSearch()
        sut.search("  ")
        await runningTask?.value

        #expect(sut.state == .idle)
    }

    @Test("Ignores the cancelled error")
    func ignoresCancelledError() async {
        let stub = RepositorySearchingStub { _, _ throws(RepositorySearchError) in throw .cancelled }
        let sut = makeSUT(stub)

        sut.search("swift")
        await sut.searchTask?.value

        #expect(sut.state == .loading)
    }

    // MARK: - Equivalent Queries

    @Test("Keeps the running search when the query changes only in case or surrounding spaces")
    func keepsRunningSearchForEquivalentQuery() async {
        let stub = RepositorySearchingStub { _, _ in
            try? await Task.sleep(for: .milliseconds(50))
            return [.sample()]
        }
        let sut = makeSUT(stub)

        sut.search("swift")
        let runningTask = sut.searchTask
        await stub.waitForNextSearch()
        sut.search("Swift ")
        await sut.searchTask?.value

        #expect(sut.searchTask == runningTask)
        #expect(stub.receivedQueries == ["swift"])
        #expect(sut.state == .loaded([.sample()]))
    }

    @Test("Skips an equivalent query once its results are shown")
    func skipsEquivalentQueryAfterResults() async {
        let stub = RepositorySearchingStub { _, _ in [.sample()] }
        let sut = makeSUT(stub)

        sut.search("swift")
        await sut.searchTask?.value
        sut.search("Swift")

        #expect(sut.state == .loaded([.sample()]))
        await sut.searchTask?.value
        #expect(stub.receivedQueries == ["swift"])
    }

    @Test("Searches an equivalent query again after an error")
    func searchesEquivalentQueryAgainAfterError() async {
        // The first call fails and the second succeeds.
        let stub = RepositorySearchingStub { _, call throws(RepositorySearchError) in
            guard call > 0 else { throw .network }
            return [.sample()]
        }
        let sut = makeSUT(stub)

        sut.search("swift")
        await sut.searchTask?.value
        sut.search("swift ")
        await sut.searchTask?.value

        #expect(sut.state == .loaded([.sample()]))
        #expect(stub.receivedQueries == ["swift", "swift"])
    }

    @Test("Searches the same query again after the query is cleared")
    func searchesSameQueryAgainAfterClearing() async {
        let stub = RepositorySearchingStub { _, _ in [.sample()] }
        let sut = makeSUT(stub)

        sut.search("swift")
        await sut.searchTask?.value
        sut.search("")
        sut.search("swift")
        await sut.searchTask?.value

        #expect(sut.state == .loaded([.sample()]))
        #expect(stub.receivedQueries == ["swift", "swift"])
    }

    // MARK: - Blank Query

    @Test("Goes back to idle for a blank query without searching", arguments: ["", "   ", "\n\t"])
    func returnsToIdleForBlankQuery(query: String) async {
        let stub = RepositorySearchingStub { _, _ in [.sample()] }
        let sut = makeSUT(stub)

        sut.search(query)
        await sut.searchTask?.value

        #expect(sut.state == .idle)
        #expect(stub.receivedQueries.isEmpty)
    }

    // MARK: - Errors

    @Test("Shows the search error")
    func showsSearchError() async {
        let stub = RepositorySearchingStub { _, _ throws(RepositorySearchError) in throw .network }
        let sut = makeSUT(stub)

        sut.search("swift")
        await sut.searchTask?.value

        #expect(sut.state == .error(.network))
    }

    @Test("Retries the last query")
    func retriesLastQuery() async {
        // The first call fails and the retry succeeds.
        let stub = RepositorySearchingStub { _, call throws(RepositorySearchError) in
            guard call > 0 else { throw .network }
            return [.sample()]
        }
        let sut = makeSUT(stub)

        sut.search("swift")
        await sut.searchTask?.value
        sut.retry()
        await sut.searchTask?.value

        #expect(sut.state == .loaded([.sample()]))
        #expect(stub.receivedQueries == ["swift", "swift"])
    }

    // MARK: - Helpers

    private func makeSUT(_ stub: RepositorySearchingStub, debounce: Duration = .zero) -> SearchViewModel {
        SearchViewModel(useCase: SearchRepositoriesUseCase(repository: stub), debounce: debounce)
    }
}
