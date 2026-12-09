import SwiftUI
import WattKit

/// One rate over 60 s on its own scale, captioned with the current rate and the peak (`NET-1`, `DSK-1`).
struct ThroughputCell: View {
    let title: LocalizedStringKey
    let label: String
    let reports: [Report]
    let timeRange: ClosedRange<Date>
    let value: (Report) -> Double?

    var body: some View {
        let peak = ChartData.maximum(in: self.reports, values: [self.value])
        let scale = ThroughputScale.bytesPerSecond(highest: peak ?? 0)
        let current = ValueFormat.rate(self.reports.last.flatMap(self.value))
        let detail = String(localized: "peak \(ValueFormat.rate(peak))")
        return MetricCell(
            title: self.title,
            value: current,
            detail: detail,
            chart: MetricGraph(points: ChartData.points(of: .total, in: self.reports, value: self.value), timeRange: self.timeRange, maximum: scale)
        )
        .accessibilityLabel(self.label)
        .accessibilityValue([current, detail].joined(separator: ", "))
    }
}
