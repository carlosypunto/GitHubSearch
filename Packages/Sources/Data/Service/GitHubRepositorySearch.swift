import Foundation
import Domain

public struct GitHubRepositorySearch: RepositorySearching {
    private let session: URLSession
    private let baseURL: URL
    private let perPage: Int
    private let now: @Sendable () -> Date

    public init(
        session: URLSession = .shared,
        baseURL: URL = URL(string: "https://api.github.com")!,
        perPage: Int = 30,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.session = session
        self.baseURL = baseURL
        self.perPage = perPage
        self.now = now
    }

    public func search(query: String) async throws(RepositorySearchError) -> [Repository] {
        let request = makeRequest(query: query)

        let result: (Foundation.Data, URLResponse)
        do {
            result = try await session.data(for: request)
        } catch {
            throw GitHubResponseMapper.error(from: error)
        }

        return try GitHubResponseMapper.repositories(from: result.0, response: result.1, now: now())
    }

    func makeRequest(query: String) -> URLRequest {
        var components = URLComponents(
            url: baseURL.appending(path: "search/repositories"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "per_page", value: String(perPage)),
        ]
        // URLComponents doesn't encode "+", and the server would read it as a space ("c++" → "c  ").
        components.percentEncodedQuery = components.percentEncodedQuery?
            .replacingOccurrences(of: "+", with: "%2B")

        var request = URLRequest(url: components.url!)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        return request
    }
}
