import Foundation
import Testing
@testable import Data

@Suite("GitHubErrorDTO - decoding")
struct GitHubErrorDTOTests {
    private let decoder = JSONDecoder.gitHub

    @Test("Decodes the 422 validation error")
    func decodesValidationFailed() throws {
        let dto = try decoder.decode(GitHubErrorDTO.self, from: Fixture.data("search_422"))

        #expect(dto.message == "Validation Failed")
        #expect(dto.status == "422")
        #expect(dto.documentationURL == "https://docs.github.com/v3/search")

        let errors = try #require(dto.errors)
        #expect(errors.count == 1)

        let error = try #require(errors.first)
        #expect(error.resource == "Search")
        #expect(error.field == "q")
        #expect(error.code == "missing")
    }

    @Test("Decodes an error body without errors or status (403, 404…)")
    func decodesMinimalErrorBody() throws {
        let json = Foundation.Data("""
        {
          "message": "API rate limit exceeded",
          "documentation_url": "https://docs.github.com/rest/overview/rate-limits-for-the-rest-api"
        }
        """.utf8)

        let dto = try decoder.decode(GitHubErrorDTO.self, from: json)

        #expect(dto.message == "API rate limit exceeded")
        #expect(dto.documentationURL != nil)
        #expect(dto.errors == nil)
        #expect(dto.status == nil)
    }

    @Test("Decodes validation errors with message instead of field")
    func decodesErrorItemWithMessage() throws {
        let json = Foundation.Data("""
        {
          "message": "Validation Failed",
          "errors": [{ "message": "The search is longer than 256 characters.", "resource": "Search", "code": "invalid" }]
        }
        """.utf8)

        let dto = try decoder.decode(GitHubErrorDTO.self, from: json)
        let error = try #require(dto.errors?.first)

        #expect(error.field == nil)
        #expect(error.message == "The search is longer than 256 characters.")
        #expect(error.code == "invalid")
    }
}
