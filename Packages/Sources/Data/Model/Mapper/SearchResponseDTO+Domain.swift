import Domain

extension SearchResponseDTO.Item {
    func toDomain() -> Repository {
        Repository(
            id: id,
            name: name,
            owner: .init(login: owner.login, avatarURL: owner.avatarURL),
            description: description,
            stars: stargazersCount,
            forks: forksCount,
            openIssues: openIssuesCount,
            language: language,
            updatedAt: updatedAt,
            url: htmlURL
        )
    }
}
