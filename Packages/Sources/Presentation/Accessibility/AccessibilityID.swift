/// Accessibility identifiers of Presentation's views.
enum AccessibilityID {

    // MARK: - Search

    enum Search {
        static let idle = "search.idle"
        static let loading = "search.loading"
        static let results = "search.results"
        static let empty = "search.empty"
        static let error = "search.error"

        static func resultRow(_ fullName: String) -> String {
            "search.result.\(fullName)"
        }
    }

    // MARK: - Detail

    enum Detail {
        static let view = "detail"
        static let title = "detail.title"
        static let owner = "detail.owner"
        static let stars = "detail.stars"
        static let forks = "detail.forks"
        static let openIssues = "detail.openIssues"
        static let language = "detail.language"
        static let updated = "detail.updated"
        static let openOnGitHub = "detail.openOnGitHub"
    }
}
