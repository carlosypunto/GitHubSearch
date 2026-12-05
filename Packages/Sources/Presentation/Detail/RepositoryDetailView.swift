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
                    if let description = repository.description {
                        Text(verbatim: description)
                            .font(Typography.body)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                DetailRow("Owner", value: repository.owner.login)
                DetailRow("Stars", value: repository.stars.formatted())
                DetailRow("Forks", value: repository.forks.formatted())
                DetailRow("Open issues", value: repository.openIssues.formatted())
                if let language = repository.language {
                    DetailRow("Language", value: language)
                }
                DetailRow("Updated", value: repository.updatedAt.formatted(date: .abbreviated, time: .omitted))
            }

            Section {
                Link(destination: repository.url) {
                    Text(key: "Open on GitHub")
                }
            }
        }
        .navigationTitle(Text(verbatim: repository.name))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Detail Row

private struct DetailRow: View {
    private let title: LocalizedStringKey
    private let value: String

    init(_ title: LocalizedStringKey, value: String) {
        self.title = title
        self.value = value
    }

    var body: some View {
        LabeledContent {
            Text(verbatim: value)
        } label: {
            Text(key: title)
        }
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
