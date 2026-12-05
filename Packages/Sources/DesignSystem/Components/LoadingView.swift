import SwiftUI

/// Centered progress indicator with an optional label.
public struct LoadingView: View {
    private let label: Text?

    /// Default Constructor
    /// - Parameter label: should be already localized by the caller
    public init(_ label: Text? = nil) {
        self.label = label
    }

    public var body: some View {
        ProgressView {
            label
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Previews

#Preview("Without label") {
    LoadingView()
}

#Preview("With label") {
    LoadingView(Text(verbatim: "Searching…"))
}
