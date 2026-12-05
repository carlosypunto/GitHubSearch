import Foundation
import Synchronization

/// URLProtocol that replies with a fixed stub and stores the last request.
/// Shared static state: suites using it must be nested in `StubbedNetworkTests`.
final class StubURLProtocol: URLProtocol {
    struct Stub: Sendable {
        var status: Int = 200
        var headers: [String: String] = [:]
        var body = Foundation.Data()
        var failure: URLError.Code? = nil
    }

    static let stub = Mutex<Stub?>(nil)
    static let lastRequest = Mutex<URLRequest?>(nil)
    static let requestCount = Mutex(0)

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    static func reset() {
        stub.withLock { $0 = nil }
        lastRequest.withLock { $0 = nil }
        requestCount.withLock { $0 = 0 }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let request = self.request
        Self.lastRequest.withLock { $0 = request }
        Self.requestCount.withLock { $0 += 1 }

        guard let stub = Self.stub.withLock({ $0 }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.resourceUnavailable))
            return
        }
        if let failure = stub.failure {
            client?.urlProtocol(self, didFailWithError: URLError(failure))
            return
        }

        let response = HTTPURLResponse(
            url: request.url!,
            statusCode: stub.status,
            httpVersion: "HTTP/2",
            headerFields: stub.headers
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: stub.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
