import DesignSystem
import Domain
import SwiftUI

public struct SearchView: View {
    @State private var viewModel: SearchViewModel
    @State private var query = ""

    public init(viewModel: SearchViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        NavigationStack {
            SearchContentView(state: viewModel.state, onRetry: { viewModel.retry() })
                .navigationTitle(Text(key: "Repositories"))
                .navigationDestination(for: Repository.self) { repository in
                    RepositoryDetailView(repository: repository)
                }
                .searchable(text: $query, prompt: Text(key: "Search GitHub"))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onChange(of: query) { _, newQuery in
                    viewModel.search(newQuery)
                }
        }
    }
}

// MARK: - Previews

#if DEBUG

#Preview {
    SearchView(viewModel: .preview)
}

#endif
