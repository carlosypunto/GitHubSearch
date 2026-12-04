import Foundation
import Domain

/// Translates responses and transport errors into domain results.
/// Pure functions: tested without network or URLProtocol.
enum GitHubResponseMapper {

    // MARK: - HTTP Response

    static func repositories(
        from data: Foundation.Data,
        response: URLResponse,
        now: Date
    ) throws(RepositorySearchError) -> [Repository] {
        guard let http = response as? HTTPURLResponse else {
            throw RepositorySearchError.unknown
        }

        switch http.statusCode {
        case 200..<300:
            do {
                return try JSONDecoder.gitHub
                    .decode(SearchResponseDTO.self, from: data)
                    .items
                    .map { $0.toDomain() }
            } catch {
                throw RepositorySearchError.unknown
            }

        case 422:
            throw RepositorySearchError.invalidQuery

        case 429:
            throw RepositorySearchError.rateLimited(retryAfter: retryDate(from: http, now: now))

        case 403 where isRateLimited(http):
            throw RepositorySearchError.rateLimited(retryAfter: retryDate(from: http, now: now))

        default:
            throw RepositorySearchError.unknown
        }
    }

    /// A 403 is only a rate limit if the quota is 0 or GitHub says when to retry.
    /// The body's `message` is not used to decide: it is free text and may change.
    static func isRateLimited(_ response: HTTPURLResponse) -> Bool {
        header("X-RateLimit-Remaining", in: response) == "0"
            || header("Retry-After", in: response) != nil
    }

    /// `Retry-After` (seconds) takes precedence; otherwise, `X-RateLimit-Reset` (epoch).
    static func retryDate(from response: HTTPURLResponse, now: Date) -> Date? {
        if let seconds = header("Retry-After", in: response).flatMap({ TimeInterval($0) }) {
            return now.addingTimeInterval(seconds)
        }
        if let epoch = header("X-RateLimit-Reset", in: response).flatMap({ TimeInterval($0) }) {
            return Date(timeIntervalSince1970: epoch)
        }
        return nil
    }

    private static func header(_ name: String, in response: HTTPURLResponse) -> String? {
        response.value(forHTTPHeaderField: name)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Transport Errors

    static func error(from error: any Error) -> RepositorySearchError {
        if error is CancellationError {
            return .cancelled
        }
        guard let urlError = error as? URLError else {
            return .unknown
        }
        switch urlError.code {
        case .cancelled:
            return .cancelled
        case .notConnectedToInternet,
                .networkConnectionLost,
                .timedOut,
                .cannotFindHost,
                .cannotConnectToHost,
                .dnsLookupFailed,
                .dataNotAllowed,
                .internationalRoamingOff:
            return .network
        default:
            return .unknown
        }
    }
}
