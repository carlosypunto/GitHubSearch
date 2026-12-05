import Foundation
import Testing
import Domain

@Suite("SearchRepositoriesUseCase - searching")
struct SearchRepositoriesUseCaseTests {

    // MARK: - Normalization

    @Test("Normalizes the query before searching", arguments: [
        ("  Swift  ", "swift"),
        ("\nSwiftUI\t", "swiftui"),
        (" Swift UI ", "swift ui"),
    ])
    func normalizesQueryBeforeSearching(query: String, expected: String) async throws {
        let mock = RepositorySearchingMock(result: .success([]))
        let useCase = SearchRepositoriesUseCase(repository: mock)

        _ = try await useCase.execute(query: query)

        #expect(mock.receivedQueries == [expected])
    }

    // MARK: - Empty Query

    @Test("Empty queries → no results without searching", arguments: ["", "   ", "\n\t"])
    func emptyQueriesReturnNoResultsWithoutSearching(query: String) async throws {
        let mock = RepositorySearchingMock(result: .success([.sample()]))
        let useCase = SearchRepositoriesUseCase(repository: mock)

        let repositories = try await useCase.execute(query: query)

        #expect(repositories.isEmpty)
        #expect(mock.receivedQueries.isEmpty)
    }

    // MARK: - Results

    @Test("Returns the repository results")
    func returnsRepositoryResults() async throws {
        let expected: [Repository] = [.sample(id: 1, name: "swift"), .sample(id: 2, name: "swift-format")]
        let mock = RepositorySearchingMock(result: .success(expected))
        let useCase = SearchRepositoriesUseCase(repository: mock)

        let repositories = try await useCase.execute(query: "swift")

        #expect(repositories == expected)
    }

    // MARK: - Errors

    @Test("Repository errors → same error", arguments: [
        RepositorySearchError.rateLimited(retryAfter: Date(timeIntervalSince1970: 1_795_199_060)),
        .rateLimited(retryAfter: nil),
        .invalidQuery,
        .network,
        .cancelled,
        .unknown,
    ])
    func repositoryErrorsArePropagated(error: RepositorySearchError) async {
        let mock = RepositorySearchingMock(result: .failure(error))
        let useCase = SearchRepositoriesUseCase(repository: mock)

        await #expect(throws: error) {
            try await useCase.execute(query: "swift")
        }
    }
}
