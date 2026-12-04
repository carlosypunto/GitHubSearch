import Foundation
import Testing
import Domain
@testable import Data

@Suite("GitHubResponseMapper - mapping")
struct GitHubResponseMapperTests {
    private let now = Date(timeIntervalSince1970: 1_795_199_000)

    // MARK: - 2xx

    @Test("200 → repositories mapped to Domain")
    func mapsSuccessfulResponse() throws {
        let repositories = try GitHubResponseMapper.repositories(
            from: Fixture.data("search_ok"),
            response: Fixture.httpResponse("search_ok"),
            now: now
        )

        #expect(repositories.count == 5)
        let first = try #require(repositories.first)
        #expect(first.id == 44_838_949)
        #expect(first.fullName == "swiftlang/swift")
        #expect(first.stars == 70_673)
        #expect(first.forks == 11_205)
        #expect(first.openIssues == 9_705)
        #expect(first.url == URL(string: "https://github.com/swiftlang/swift"))
        #expect(first.owner.avatarURL == URL(string: "https://avatars.githubusercontent.com/u/42816656?v=4"))
    }

    @Test("200 with missing optionals → nil in Domain")
    func keepsMissingOptionalsAsNil() throws {
        let repositories = try GitHubResponseMapper.repositories(
            from: Fixture.data("search_ok_without_description_and_ language"),
            response: Fixture.httpResponse("search_ok"),
            now: now
        )
        let swifter = try #require(repositories.first { $0.name == "SwifterSwift" })

        #expect(swifter.description == nil)
        #expect(swifter.language == nil)
    }

    @Test("200 with no results → empty array")
    func mapsEmptyResponse() throws {
        let repositories = try GitHubResponseMapper.repositories(
            from: Fixture.data("search_empty"),
            response: Fixture.httpResponse("search_empty"),
            now: now
        )
        #expect(repositories.isEmpty)
    }

    @Test("200 with malformed body → unknown")
    func malformedBodyIsUnknown() {
        #expect(throws: RepositorySearchError.unknown) {
            try GitHubResponseMapper.repositories(
                from: Foundation.Data("not json".utf8),
                response: Fixture.httpResponse(status: 200),
                now: now
            )
        }
    }

    // MARK: - HTTP Errors

    @Test("422 → invalidQuery")
    func validationFailedIsInvalidQuery() {
        #expect(throws: RepositorySearchError.invalidQuery) {
            try GitHubResponseMapper.repositories(
                from: Fixture.data("search_422"),
                response: Fixture.httpResponse("search_422"),
                now: now
            )
        }
    }

    @Test("403 with remaining 0 → rateLimited until X-RateLimit-Reset")
    func forbiddenWithoutQuotaUsesResetDate() {
        #expect(throws: RepositorySearchError.rateLimited(retryAfter: Date(timeIntervalSince1970: 1_795_199_390))) {
            try GitHubResponseMapper.repositories(
                from: Fixture.data("search_rate_limited"),
                response: Fixture.httpResponse("search_rate_limited"),
                now: now
            )
        }
    }

    @Test("429 with Retry-After → Retry-After takes precedence over X-RateLimit-Reset")
    func retryAfterTakesPrecedence() throws {
        var (_, fields) = try Fixture.headers("search_rate_limited")
        fields["retry-after"] = "30"

        #expect(throws: RepositorySearchError.rateLimited(retryAfter: now.addingTimeInterval(30))) {
            try GitHubResponseMapper.repositories(
                from: Foundation.Data(),
                response: Fixture.httpResponse(status: 429, fields: fields),
                now: now
            )
        }
    }

    @Test("429 without headers → rateLimited without date")
    func tooManyRequestsWithoutHeadersHasNoRetryDate() {
        #expect(throws: RepositorySearchError.rateLimited(retryAfter: nil)) {
            try GitHubResponseMapper.repositories(
                from: Foundation.Data(),
                response: Fixture.httpResponse(status: 429),
                now: now
            )
        }
    }

    @Test("403 with remaining quota and no Retry-After → unknown")
    func forbiddenWithQuotaIsUnknown() throws {
        var (_, fields) = try Fixture.headers("search_rate_limited")
        fields["x-ratelimit-remaining"] = "5"

        #expect(throws: RepositorySearchError.unknown) {
            try GitHubResponseMapper.repositories(
                from: Foundation.Data(),
                response: Fixture.httpResponse(status: 403, fields: fields),
                now: now
            )
        }
    }

    @Test("Other status codes → unknown", arguments: [404, 500, 503])
    func otherStatusCodesAreUnknown(status: Int) {
        #expect(throws: RepositorySearchError.unknown) {
            try GitHubResponseMapper.repositories(
                from: Foundation.Data(),
                response: Fixture.httpResponse(status: status),
                now: now
            )
        }
    }

    @Test("Non-HTTP response → unknown")
    func nonHTTPResponseIsUnknown() {
        let response = URLResponse(url: Fixture.searchURL, mimeType: nil, expectedContentLength: 0, textEncodingName: nil)
        #expect(throws: RepositorySearchError.unknown) {
            try GitHubResponseMapper.repositories(from: Foundation.Data(), response: response, now: now)
        }
    }

    // MARK: - Transport Errors

    @Test("Connectivity URLError → network", arguments: [
        URLError.Code.notConnectedToInternet, .networkConnectionLost, .timedOut,
        .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed,
    ])
    func connectivityErrorsAreNetwork(code: URLError.Code) {
        #expect(GitHubResponseMapper.error(from: URLError(code)) == .network)
    }

    @Test("Cancellation → cancelled")
    func cancellationIsCancelled() {
        #expect(GitHubResponseMapper.error(from: URLError(.cancelled)) == .cancelled)
        #expect(GitHubResponseMapper.error(from: CancellationError()) == .cancelled)
    }

    @Test("Other errors → unknown")
    func otherErrorsAreUnknown() {
        #expect(GitHubResponseMapper.error(from: URLError(.badServerResponse)) == .unknown)
        #expect(GitHubResponseMapper.error(from: DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: ""))) == .unknown)
    }
}
