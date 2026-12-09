import Charts
import SwiftUI

/// One small line graph: the last 60 seconds on a fixed scale from 0 to `maximum` (`UI-7a`, `UI-8`). Each segment is its
/// own line, so missing values leave gaps (`UI-9`); a lone value between gaps is a dot.
struct MetricChart: View {
    let points: [ChartPoint]
    let timeRange: ClosedRange<Date>
    let maximum: Double

    var body: some View {
        return Chart(self.points) { point in
            LineMark(
                x: .value("Time", point.date),
                y: .value("Value", point.value),
                series: .value("Segment", "\(point.series.rawValue)-\(point.segment)")
            )
            .foregroundStyle(ChartPalette.color(for: point.series))
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

            if point.isIsolated == true {
                PointMark(x: .value("Time", point.date), y: .value("Value", point.value))
                    .foregroundStyle(ChartPalette.color(for: point.series))
                    .symbolSize(20)
            }
        }
        .chartXScale(domain: self.timeRange)
        // The padding keeps a line at 0 or at the maximum from losing half its stroke to the plot's edge.
        .chartYScale(domain: 0 ... self.maximum, range: .plotDimension(startPadding: 2, endPadding: 2))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
        .chartPlotStyle { plot in
            plot.background(ChartPalette.plotBackground)
                .clipShape(.rect(cornerRadius: 4))
        }
    }
}
