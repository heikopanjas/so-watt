import SwiftUI

/// A volume's used space as a bar (`DSK-1`), in the same box the graphs use. Without a value the box stays empty.
struct SpaceBar: View {
    private static let barHeight: CGFloat = 10

    let usedPercent: Double?

    var body: some View {
        return GeometryReader { geometry in
            // Without a value there is no bar at all, so it never reads as 0 % used (`UI-9`).
            if let fraction = self.fraction {
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.15))
                    Capsule()
                        .fill(ChartPalette.color(for: .total))
                        .frame(width: geometry.size.width * fraction)
                }
                .frame(height: Self.barHeight)
                .frame(maxHeight: .infinity)
            }
        }
        .padding(.horizontal, 10)
        .background(ChartPalette.plotBackground)
        .clipShape(.rect(cornerRadius: 4))
        .accessibilityHidden(true)
    }

    private var fraction: CGFloat? {
        guard let usedPercent = self.usedPercent else {
            return nil
        }

        return CGFloat(min(max(usedPercent, 0), 100) / 100)
    }
}
