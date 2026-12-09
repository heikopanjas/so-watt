import SwiftUI

/// Names the CPU's three lines, so they are not told apart by colour alone (`UI-10`).
struct SeriesLegend: View {
    let series: [ChartSeries]

    var body: some View {
        return VStack(alignment: .leading, spacing: 2) {
            ForEach(self.series, id: \.self) { line in
                HStack(spacing: 4) {
                    Capsule()
                        .fill(ChartPalette.color(for: line))
                        .frame(width: 10, height: 3)
                    Text(line.label)
                        .foregroundStyle(ChartPalette.secondaryText)
                }
            }
        }
        .font(.caption2)
    }
}
