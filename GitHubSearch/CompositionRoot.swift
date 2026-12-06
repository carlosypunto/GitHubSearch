import Data
import Domain
import Presentation

enum CompositionRoot {

    // MARK: - Factories

    @MainActor
    static func makeSearchViewModel() -> SearchViewModel {
        let remote = GitHubRepositorySearch()
        let repository = CachedRepositorySearch(remote: remote)
        let useCase = SearchRepositoriesUseCase(repository: repository)
        return SearchViewModel(useCase: useCase)
    }
}
