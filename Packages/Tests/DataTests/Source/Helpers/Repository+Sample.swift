import Foundation
import Domain

extension Repository {
    static func sample(id: Int = 1, name: String = "swift") -> Repository {
        Repository(
            id: id,
            name: name,
            owner: Owner(
                login: "swiftlang",
                avatarURL: URL(string: "https://avatars.githubusercontent.com/u/42816656?v=4")!
            ),
            description: "The Swift Programming Language",
            stars: 70_587,
            forks: 10_913,
            openIssues: 9_602,
            language: "C++",
            updatedAt: Date(timeIntervalSince1970: 1_796_469_000),
            url: URL(string: "https://github.com/swiftlang/\(name)")!
        )
    }
}
