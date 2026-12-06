import XCTest

final class SearchFlowUITests: XCTestCase {

    // MARK: - Happy Path

    @MainActor
    func testSearchingOpensRepositoryDetail() throws {
        continueAfterFailure = false
        let app = launchApp()

        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: timeout), "Search field not found")
        searchField.tap()
        searchField.typeText("swift")

        let row = element(in: app, id: "search.result.swiftlang/swift")
        XCTAssertTrue(row.waitForExistence(timeout: timeout), "Result row not found")
        XCTAssertTrue(element(in: app, id: "search.result.swiftlang/swift-format").exists)
        XCTAssertFalse(element(in: app, id: "search.result.octocat/hello-world").exists)

        row.tap()

        let title = element(in: app, id: "detail.title")
        XCTAssertTrue(title.waitForExistence(timeout: timeout), "Detail not shown")
        XCTAssertEqual(title.label, "swiftlang/swift")

        for id in ["detail.owner", "detail.stars", "detail.forks", "detail.language"] {
            XCTAssertTrue(element(in: app, id: id).exists, "Missing detail field \(id)")
        }
    }

    // MARK: - Helpers

    private let timeout: TimeInterval = 5

    @MainActor
    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        // Runs offline: makes the app use a fake remote with fixed repositories.
        app.launchArguments = ["-ui-testing"]
        app.launch()
        return app
    }

    @MainActor
    private func element(in app: XCUIApplication, id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }
}
