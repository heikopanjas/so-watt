import Foundation

/// One line in a graph: the processor's total, or for the CPU also its E and P clusters (`UI-10`).
enum ChartSeries: String, CaseIterable {
    case total
    case efficiency
    case performance

    /// The series a processor's graphs draw: the CPU draws all three, GPU and ANE only the total.
    static func all(hasClusters: Bool) -> [ChartSeries] {
        if hasClusters == true {
            return Self.allCases
        }

        return [.total]
    }

    /// The cluster key in a ``WattKit/ProcessorReport``; `nil` for the total.
    var clusterName: String? {
        switch self {
            case .total:
                return nil
            case .efficiency:
                return "E"
            case .performance:
                return "P"
        }
    }

    var label: String {
        switch self {
            case .total:
                return String(localized: "Total")
            case .efficiency:
                return String(localized: "E")
            case .performance:
                return String(localized: "P")
        }
    }
}
