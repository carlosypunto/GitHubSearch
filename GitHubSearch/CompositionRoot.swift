import Data
import Domain
import Presentation
import Foundation

enum CompositionRoot {

    // MARK: - Factories

    @MainActor
    static func makeSearchViewModel() -> SearchViewModel {
        let repository = CachedRepositorySearch(remote: makeRemote())
        let useCase = SearchRepositoriesUseCase(repository: repository)
        return SearchViewModel(useCase: useCase)
    }

    // MARK: - Remote

    private static func makeRemote() -> any RepositorySearching {
        #if DEBUG

        // An offline fake when UI tests launch the app with `-ui-testing`.
        if ProcessInfo.processInfo.arguments.contains(LaunchArgument.uiTesting) {
            return UITestRepositorySearch()
        }

        #endif

        return GitHubRepositorySearch()
    }
}

// MARK: - Launch Arguments

enum LaunchArgument {
    static let uiTesting = "-ui-testing"
}
