import DesignSystem
import Domain
import SwiftUI

struct SearchContentView: View {
    let state: SearchViewModel.State
    let onRetry: @MainActor () -> Void

    var body: some View {
        switch state {
        case .idle:
            ContentUnavailableView {
                Label {
                    Text(key: "Search GitHub repositories")
                } icon: {
                    Image(systemName: "magnifyingglass")
                }
            } description: {
                Text(key: "Type a name, topic or keyword.")
            }

        case .loading:
            LoadingView(Text(key: "Searching…"))

        case .loaded(let repositories):
            List(repositories) { repository in
                NavigationLink(value: repository) {
                    RepositoryRow(
                        title: repository.fullName,
                        description: repository.description,
                        stars: repository.stars,
                        language: repository.language
                    )
                }
            }

        case .empty:
            // System view, already localized by SwiftUI.
            ContentUnavailableView.search

        case .error(let error):
            ErrorView(
                title: Text(key: "Search failed"),
                message: error.message,
                retryTitle: Text(key: "Retry"),
                retry: onRetry
            )
        }
    }
}

// MARK: - Error Messages

private extension RepositorySearchError {
    var message: Text {
        switch self {
        case .rateLimited(let retryAfter?):
            Text(key: "GitHub's search limit was reached. Try again after \(retryAfter, format: .dateTime.hour().minute()).")
        case .rateLimited(nil):
            Text(key: "GitHub's search limit was reached. Try again in a minute.")
        case .invalidQuery:
            Text(key: "GitHub couldn't process this search. Try different terms.")
        case .network:
            Text(key: "Check your internet connection and try again.")
        case .cancelled, .unknown:
            Text(key: "Something went wrong. Try again.")
        }
    }
}

// MARK: - Previews

#if DEBUG

#Preview("Idle") {
    SearchContentView(state: .idle, onRetry: {})
}

#Preview("Loading") {
    SearchContentView(state: .loading, onRetry: {})
}

#Preview("Loaded") {
    NavigationStack {
        SearchContentView(state: .loaded(Repository.samples), onRetry: {})
    }
}

#Preview("Empty") {
    SearchContentView(state: .empty, onRetry: {})
}

#Preview("Network error") {
    SearchContentView(state: .error(.network), onRetry: {})
}

#Preview("Rate limited") {
    SearchContentView(state: .error(.rateLimited(retryAfter: .now.addingTimeInterval(60))), onRetry: {})
}

#endif
