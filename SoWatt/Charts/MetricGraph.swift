import SwiftUI

/// One small line graph: the last 60 seconds on a fixed scale from 0 to `maximum` (`UI-7a`, `UI-8`). Missing values
/// leave gaps, a lone value between gaps is a dot (`UI-9`).
///
/// Drawn as SwiftUI paths rather than with Swift Charts: each Swift Charts line graph took about 50 MB of graphics
/// memory, so the open panel used 300–450 MB; the six path graphs together take a few MB (NF-7).
struct MetricGraph: View {
    private static let cornerRadius: CGFloat = 4
    /// Thin lines, so a busy 60 s graph stays readable; a lone value's dot is a little wider than the line.
    private static let lineStyle = StrokeStyle(lineWidth: 1.25, lineCap: .round, lineJoin: .round)

    let points: [ChartPoint]
    let timeRange: ClosedRange<Date>
    let maximum: Double

    var body: some View {
        return ZStack {
            ForEach(self.lines, id: \.self) { line in
                let points = self.points(of: line)
                GraphLine(points: points, timeRange: self.timeRange, maximum: self.maximum)
                    .stroke(ChartPalette.color(for: line), style: Self.lineStyle)
                GraphDots(points: points, timeRange: self.timeRange, maximum: self.maximum)
                    .fill(ChartPalette.color(for: line))
            }
        }
        .background(ChartPalette.plotBackground)
        .clipShape(.rect(cornerRadius: Self.cornerRadius))
        // The caption next to it carries the name and the current value for VoiceOver.
        .accessibilityHidden(true)
    }

    /// The series that have points, in display order, so the total is drawn below E and P.
    private var lines: [ChartSeries] {
        return ChartSeries.allCases.filter { line in
            return self.points.contains { $0.series == line }
        }
    }

    private func points(of line: ChartSeries) -> [ChartPoint] {
        return self.points.filter { $0.series == line }
    }
}
