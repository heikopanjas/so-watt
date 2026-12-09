import SwiftUI

/// Keeps a row's columns aligned where it has no third graph (`UI-7`).
struct EmptyCell: View {
    var body: some View {
        return Color.clear
            .accessibilityHidden(true)
    }
}
