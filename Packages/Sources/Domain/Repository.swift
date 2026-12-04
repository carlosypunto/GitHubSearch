
import Foundation

public struct Repository: Sendable, Identifiable, Hashable {
    public let id: Int
    public let name: String
    public let owner: Owner
    public let description: String?
    public let stars: Int
    public let forks: Int
    public let openIssues: Int
    public let language: String?
    public let updatedAt: Date
    public let url: URL

    public var fullName: String { "\(owner.login)/\(name)" }

    public init(
        id: Int,
        name: String,
        owner: Owner,
        description: String?,
        stars: Int,
        forks: Int,
        openIssues: Int,
        language: String?,
        updatedAt: Date,
        url: URL
    ) {
        self.id = id
        self.name = name
        self.owner = owner
        self.description = description
        self.stars = stars
        self.forks = forks
        self.openIssues = openIssues
        self.language = language
        self.updatedAt = updatedAt
        self.url = url
    }
}

extension Repository {
    public struct Owner: Sendable, Hashable {
        public let login: String
        public let avatarURL: URL

        public init(login: String, avatarURL: URL) {
            self.login = login
            self.avatarURL = avatarURL
        }
    }
}
