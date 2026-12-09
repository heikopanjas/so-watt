import SwiftUI

/// A row's name, with a legend when its graphs draw more than one line, so lines are never told apart by colour alone.
struct RowLabel: View {
    let title: String
    let legend: [ChartSeries]

    var body: some View {
        return VStack(alignment: .leading, spacing: 4) {
            Text(self.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ChartPalette.primaryText)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            if self.legend.count > 1 {
                SeriesLegend(series: self.legend)
            }
        }
        .frame(width: PanelLayout.labelWidth, alignment: .leading)
    }
}
