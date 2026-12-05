import Foundation
import Testing

extension Fixture {
    static let searchURL = URL(string: "https://api.github.com/search/repositories")!

    /// Reads a `.headers` file (`curl -D` output): status line and header fields.
    /// Accepts both `\n` and `\r\n` line endings.
    static func headers(_ name: String) throws -> (status: Int, fields: [String: String]) {
        let raw = String(decoding: try data(name, withExtension: "headers"), as: UTF8.self)
        let lines = raw
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let statusLine = try #require(lines.first, "\(name).headers is empty")
        let status = try #require(
            statusLine.split(separator: " ").dropFirst().first.flatMap { Int($0) },
            "Invalid status line: \(statusLine)"
        )

        var fields: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            fields[key] = value
        }
        return (status, fields)
    }

    static func httpResponse(status: Int, fields: [String: String] = [:]) -> HTTPURLResponse {
        HTTPURLResponse(url: searchURL, statusCode: status, httpVersion: "HTTP/2", headerFields: fields)!
    }

    static func httpResponse(_ name: String) throws -> HTTPURLResponse {
        let (status, fields) = try headers(name)
        return httpResponse(status: status, fields: fields)
    }
}
