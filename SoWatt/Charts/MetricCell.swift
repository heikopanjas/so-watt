import SwiftUI

/// A graph with its caption: what it shows on the left, the current value and a detail such as the scale on the right.
struct MetricCell<Content: View>: View {
    let title: LocalizedStringKey
    let value: String
    let detail: String?
    let chart: Content

    var body: some View {
        return VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(self.title)
                    .foregroundStyle(ChartPalette.secondaryText)
                Spacer(minLength: 4)
                Text(self.value)
                    .foregroundStyle(ChartPalette.primaryText)
                    .monospacedDigit()
                if let detail = self.detail {
                    Text(detail)
                        .foregroundStyle(ChartPalette.secondaryText)
                        .monospacedDigit()
                }
            }
            .font(.caption)
            .lineLimit(1)

            self.chart
        }
        .accessibilityElement(children: .combine)
    }
}
