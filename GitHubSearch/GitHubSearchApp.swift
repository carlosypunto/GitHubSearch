import Presentation
import SwiftUI

@main
struct GitHubSearchApp: App {
    // Built once in the App's init and kept alive for the whole launch,
    // so the cache inside the graph is never recreated by a body update.
    @State private var searchViewModel = CompositionRoot.makeSearchViewModel()

    var body: some Scene {
        WindowGroup {
            SearchView(viewModel: searchViewModel)
        }
    }
}
