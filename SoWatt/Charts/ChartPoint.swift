import Foundation

/// One plotted value. `segment` numbers the stretches of a series between missing values, so a gap stays a gap and is
/// never drawn as 0 (`UI-9`).
struct ChartPoint: Equatable, Identifiable {
    let series: ChartSeries
    let segment: Int
    let date: Date
    let value: Double

    /// The only value in its segment: a line needs two points, so it is drawn as a dot.
    let isIsolated: Bool

    var id: String {
        return "\(self.series.rawValue)-\(self.date.timeIntervalSinceReferenceDate)"
    }
}
