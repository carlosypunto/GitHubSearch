import SwiftUI

extension Text {
    init(key: LocalizedStringKey) {
        self.init(key, bundle: .module)
    }
}
