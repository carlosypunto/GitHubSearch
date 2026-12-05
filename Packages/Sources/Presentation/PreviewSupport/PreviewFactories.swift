#if DEBUG

import Domain

// MARK: - Use Case

extension SearchRepositoriesUseCase {
    static let preview = SearchRepositoriesUseCase(repository: PreviewRepositorySearch())
}

// MARK: - View Model

extension SearchViewModel {
    static var preview: SearchViewModel {
        SearchViewModel(useCase: .preview)
    }
}

#endif
