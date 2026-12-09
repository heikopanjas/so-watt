import SwiftUI
import WattKit

/// One processor's graph pair: load in % and power draw in W (`UI-7`).
struct ProcessorRow: View {
    let processor: Processor
    let reports: [Report]
    let timeRange: ClosedRange<Date>
    let powerScale: Double

    /// Without a calibrated peak the power graph shows plain watts, without a scale to compare against (`UI-17`).
    let isCalibrated: Bool

    var body: some View {
        let series = ChartSeries.all(hasClusters: self.processor == .cpu)
        return HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(self.processor.label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ChartPalette.primaryText)
                if series.count > 1 {
                    SeriesLegend(series: series)
                }
            }
            .frame(width: 48, alignment: .leading)

            MetricCell(
                title: "Load",
                value: ValueFormat.load(ChartData.latest(of: .load, for: self.processor, in: self.reports)),
                scale: nil,
                chart: MetricChart(points: ChartData.points(of: .load, for: self.processor, series: series, in: self.reports), timeRange: self.timeRange, maximum: 100)
            )
            .accessibilityLabel("\(self.processor.label) load")

            MetricCell(
                title: "Power",
                value: ValueFormat.power(ChartData.latest(of: .power, for: self.processor, in: self.reports)),
                scale: self.powerScaleText,
                chart: MetricChart(
                    points: ChartData.points(of: .power, for: self.processor, series: series, in: self.reports), timeRange: self.timeRange, maximum: self.powerScale)
            )
            .accessibilityLabel("\(self.processor.label) power")
        }
    }

    private var powerScaleText: String? {
        guard self.isCalibrated == true else {
            return nil
        }

        return ValueFormat.power(self.powerScale)
    }
}
