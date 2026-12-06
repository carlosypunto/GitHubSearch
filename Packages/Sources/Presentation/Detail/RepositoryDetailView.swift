import DesignSystem
import Domain
import SwiftUI

struct RepositoryDetailView: View {
    let repository: Repository

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: Spacing.small) {
                    Text(verbatim: repository.fullName)
                        .font(Typography.title)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier(AccessibilityID.Detail.title)
                    if let description = repository.description {
                        Text(verbatim: description)
                            .font(Typography.body)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                DetailRow("Owner", value: repository.owner.login, id: AccessibilityID.Detail.owner)
                DetailRow("Stars", value: repository.stars.formatted(), id: AccessibilityID.Detail.stars)
                DetailRow("Forks", value: repository.forks.formatted(), id: AccessibilityID.Detail.forks)
                DetailRow(
                    "Open issues",
                    value: repository.openIssues.formatted(),
                    id: AccessibilityID.Detail.openIssues
                )
                if let language = repository.language {
                    DetailRow("Language", value: language, id: AccessibilityID.Detail.language)
                }
                DetailRow(
                    "Updated",
                    value: repository.updatedAt.formatted(date: .abbreviated, time: .omitted),
                    id: AccessibilityID.Detail.updated
                )
            }

            Section {
                Link(destination: repository.url) {
                    Text(key: "Open on GitHub")
                }
                .accessibilityIdentifier(AccessibilityID.Detail.openOnGitHub)
            }
        }
        .accessibilityIdentifier(AccessibilityID.Detail.view)
        .navigationTitle(Text(verbatim: repository.name))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Detail Row

private struct DetailRow: View {
    private let title: LocalizedStringKey
    private let value: String
    private let id: String

    init(_ title: LocalizedStringKey, value: String, id: String) {
        self.title = title
        self.value = value
        self.id = id
    }

    var body: some View {
        LabeledContent {
            Text(verbatim: value)
        } label: {
            Text(key: title)
        }
        .accessibilityIdentifier(id)
    }
}

// MARK: - Previews

#if DEBUG

#Preview {
    NavigationStack {
        RepositoryDetailView(repository: .sample())
    }
}

#endif
