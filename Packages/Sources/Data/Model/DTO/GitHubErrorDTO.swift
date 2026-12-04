struct GitHubErrorDTO: Decodable, Sendable {
    let message: String
    let errors: [Item]?
    let documentationURL: String?
    let status: String?

    enum CodingKeys: String, CodingKey {
        case message
        case errors
        case documentationURL = "documentation_url"
        case status
    }
}

extension GitHubErrorDTO {
    struct Item: Decodable, Sendable {
        let resource: String
        let field: String?
        let code: String
        let message: String?
    }
}
