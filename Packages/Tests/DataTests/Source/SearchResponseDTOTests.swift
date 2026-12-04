import Foundation
import Testing
@testable import Data

@Suite("SearchResponseDTO - decoding")
struct SearchResponseDTOTests {
    private let decoder = JSONDecoder.gitHub

    @Test("Decodes the full response")
    func decodesSuccessfulResponse() throws {
        let dto = try decoder.decode(SearchResponseDTO.self, from: Fixture.data("search_ok"))

        #expect(dto.totalCount == 451_413)
        #expect(dto.incompleteResults == false)
        #expect(dto.items.count == 5)
    }

    @Test("Decodes all fields of an item")
    func decodesItemFields() throws {
        let dto = try decoder.decode(SearchResponseDTO.self, from: Fixture.data("search_ok"))
        let item = try #require(dto.items.first)
        let expectedUpdatedAt = try Date("2026-12-04T06:40:34Z", strategy: .iso8601)

        #expect(item.id == 44_838_949)
        #expect(item.name == "swift")
        #expect(item.fullName == "swiftlang/swift")
        #expect(item.owner.login == "swiftlang")
        #expect(item.owner.avatarURL == URL(string: "https://avatars.githubusercontent.com/u/42816656?v=4"))
        #expect(item.htmlURL == URL(string: "https://github.com/swiftlang/swift"))
        #expect(item.description == "The Swift Programming Language")
        #expect(item.stargazersCount == 70_673)
        #expect(item.forksCount == 11_205)
        #expect(item.openIssuesCount == 9_705)
        #expect(item.language == "Swift")
        #expect(item.updatedAt == expectedUpdatedAt)
    }

    @Test("Tolerates missing description and language")
    func toleratesMissingOptionalFields() throws {
        let dto = try decoder.decode(SearchResponseDTO.self, from: Fixture.data("search_ok_without_description_and_ language"))
        let item = try #require(dto.items.first { $0.fullName == "SwifterSwift/SwifterSwift" })

        #expect(item.description == nil)
        #expect(item.language == nil)
        #expect(item.stargazersCount == 15_287)
    }

    @Test("Tolerates null description and language")
    func toleratesNullOptionalFields() throws {
        let json = Self.singleItemJSON(extraFields: #""description": null, "language": null,"#)
        let dto = try decoder.decode(SearchResponseDTO.self, from: json)
        let item = try #require(dto.items.first)

        #expect(item.description == nil)
        #expect(item.language == nil)
    }

    @Test("Decodes a search with no results")
    func decodesEmptyResponse() throws {
        let dto = try decoder.decode(SearchResponseDTO.self, from: Fixture.data("search_empty"))

        #expect(dto.totalCount == 0)
        #expect(dto.incompleteResults == false)
        #expect(dto.items.isEmpty)
    }

    @Test("Fails when a required field is missing")
    func failsWhenRequiredFieldIsMissing() {
        let json = Self.singleItemJSON(omitting: "name")

        #expect(throws: DecodingError.self) {
            try decoder.decode(SearchResponseDTO.self, from: json)
        }
    }

    @Test("Rejects an error body")
    func rejectsErrorBody() {
        #expect(throws: DecodingError.self) {
            try decoder.decode(SearchResponseDTO.self, from: Fixture.data("search_422"))
        }
    }
}

// MARK: - Helpers

private extension SearchResponseDTOTests {
    /// Minimal JSON with a single valid item. Allows adding fields or omitting a required one.
    static func singleItemJSON(extraFields: String = "", omitting omitted: String? = nil) -> Foundation.Data {
        let fields: [(String, String)] = [
            ("id", "1"),
            ("name", #""repo""#),
            ("full_name", #""owner/repo""#),
            ("owner", #"{"login": "owner", "avatar_url": "https://example.com/a.png"}"#),
            ("html_url", #""https://github.com/owner/repo""#),
            ("stargazers_count", "0"),
            ("forks_count", "0"),
            ("open_issues_count", "0"),
            ("updated_at", #""2026-01-01T00:00:00Z""#),
        ]
        let body = fields
            .filter { $0.0 != omitted }
            .map { "\"\($0.0)\": \($0.1)" }
            .joined(separator: ", ")

        let json = """
        {"total_count": 1, "incomplete_results": false, "items": [{ \(extraFields) \(body) }]}
        """
        return Foundation.Data(json.utf8)
    }
}
