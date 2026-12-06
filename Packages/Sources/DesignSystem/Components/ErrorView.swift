import SwiftUI

/// Error message with a retry button.
public struct ErrorView: View {
    public static let retryButtonIdentifier = "errorView.retry"

    private let title: Text
    private let message: Text?
    private let retryTitle: Text
    private let retry: @MainActor () -> Void

    /// Default Constructor
    /// - Parameters:
    ///   - title: title should be already localized by the caller
    ///   - message: message should be already localized by the caller
    ///   - retryTitle: retryTitle should be already localized by the caller
    ///   - retry: Retry should be already localized by the caller
    public init(
        title: Text,
        message: Text? = nil,
        retryTitle: Text,
        retry: @escaping @MainActor () -> Void
    ) {
        self.title = title
        self.message = message
        self.retryTitle = retryTitle
        self.retry = retry
    }

    public var body: some View {
        ContentUnavailableView {
            Label {
                title
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
        } description: {
            message
        } actions: {
            Button(action: retry) {
                retryTitle
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier(ErrorView.retryButtonIdentifier)
        }
    }
}

// MARK: - Previews

#Preview {
    ErrorView(
        title: Text(verbatim: "Something went wrong"),
        message: Text(verbatim: "Check your connection and try again."),
        retryTitle: Text(verbatim: "Retry"),
        retry: {}
    )
}
