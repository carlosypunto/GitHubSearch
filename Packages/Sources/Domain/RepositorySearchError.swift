import Foundation

public enum RepositorySearchError: Error, Sendable, Equatable {
    case rateLimited(retryAfter: Date?)
    case invalidQuery      // 422
    case network           // no conection, timeout…
    case cancelled
    case unknown
}
