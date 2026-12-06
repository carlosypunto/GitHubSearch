import SwiftUI

/// Row for a repository in a result list.
public struct RepositoryRow: View {
    private let title: String
    private let description: String?
    private let stars: Int
    private let starsAccessibilityLabel: Text
    private let language: String?

    /// Default Constructor
    /// - Parameters:
    ///   - title: title should be already localized by the caller
    ///   - description: description should be already localized by the caller
    ///   - stars: stars should be already localized by the caller
    ///   - starsAccessibilityLabel: what VoiceOver reads for the stars, should be already localized by the caller
    ///   - language: language should be already localized by the caller
    public init(
        title: String,
        description: String?,
        stars: Int,
        starsAccessibilityLabel: Text,
        language: String?
    ) {
        self.title = title
        self.description = description
        self.stars = stars
        self.starsAccessibilityLabel = starsAccessibilityLabel
        self.language = language
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text(verbatim: title)
                .font(Typography.title)

            if let description {
                Text(verbatim: description)
                    .font(Typography.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            HStack(spacing: Spacing.medium) {
                Label(stars.formatted(.number.notation(.compactName)), systemImage: "star")
                    .accessibilityLabel(starsAccessibilityLabel)
                if let language {
                    // VoiceOver reads only the language name
                    Label(language, systemImage: "chevron.left.forwardslash.chevron.right")
                        .accessibilityLabel(Text(verbatim: language))
                }
            }
            .font(Typography.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, Spacing.xSmall)
        // VoiceOver reads the row as a single element.
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview {
    List {
        RepositoryRow(
            title: "swiftlang/swift",
            description: "The Swift Programming Language",
            stars: 68_400,
            starsAccessibilityLabel: Text(verbatim: "68,400 stars"),
            language: "C++"
        )
        RepositoryRow(
            title: "carlosypunto/SearchKit",
            description: nil,
            stars: 1,
            starsAccessibilityLabel: Text(verbatim: "1 star"),
            language: "Swift"
        )
    }
}
