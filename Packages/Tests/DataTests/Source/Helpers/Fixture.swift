import Foundation
import Testing

enum Fixture {
    static func data(_ name: String, withExtension ext: String = "json") throws -> Foundation.Data {
        let fixturesURL = Bundle.module.url(
            forResource: name,
            withExtension: ext,
            subdirectory: "Fixtures"
        )

        let url = try #require(fixturesURL, "Fixture not found: \(name).\(ext)")
        return try Foundation.Data(contentsOf: url)
    }
}
