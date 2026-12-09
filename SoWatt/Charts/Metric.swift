import WattKit

/// What a graph shows: load in % or power draw in W (`UI-7`).
enum Metric {
    case load
    case power

    /// The peak of the report interval (`WK-1`); `nil` when the counter is unavailable (`WK-6`).
    func value(in report: ProcessorReport) -> Double? {
        switch self {
            case .load:
                return report.utilizationPercent?.peak
            case .power:
                return report.powerWatts?.peak
        }
    }
}
