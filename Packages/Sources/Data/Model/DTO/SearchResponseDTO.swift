import Foundation

struct SearchResponseDTO: Decodable, Sendable {
    let totalCount: Int
    let incompleteResults: Bool
    let items: [Item]

    enum CodingKeys: String, CodingKey {
        case totalCount = "total_count"
        case incompleteResults = "incomplete_results"
        case items
    }
}

extension SearchResponseDTO {
    struct Item: Decodable, Sendable {
        let id: Int
        let name: String
        let fullName: String
        let owner: Owner
        let htmlURL: URL
        let description: String?
        let stargazersCount: Int
        let forksCount: Int
        let openIssuesCount: Int
        let language: String?
        let updatedAt: Date

        enum CodingKeys: String, CodingKey {
            case id, name, owner, description, language
            case fullName = "full_name"
            case htmlURL = "html_url"
            case stargazersCount = "stargazers_count"
            case forksCount = "forks_count"
            case openIssuesCount = "open_issues_count"
            case updatedAt = "updated_at"
        }
    }

    struct Owner: Decodable, Sendable {
        let login: String
        let avatarURL: URL

        enum CodingKeys: String, CodingKey {
            case login
            case avatarURL = "avatar_url"
        }
    }
}
