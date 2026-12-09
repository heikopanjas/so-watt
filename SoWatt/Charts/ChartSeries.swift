import Foundation

/// One line in a graph: a processor's total, the CPU's E and P clusters (`UI-10`), or a disk's reads and writes
/// (`DSK-1`). Single-line graphs (memory, network) draw `total`.
enum ChartSeries: String, CaseIterable {
    case total
    case efficiency
    case performance
    case read
    case write

    /// The series a processor's graphs draw: the CPU draws total, E and P, GPU and ANE only the total.
    static func all(hasClusters: Bool) -> [ChartSeries] {
        if hasClusters == true {
            return [.total, .efficiency, .performance]
        }

        return [.total]
    }

    /// The cluster key in a ``WattKit/ProcessorReport``; `nil` for lines that are not clusters.
    var clusterName: String? {
        switch self {
            case .efficiency:
                return "E"
            case .performance:
                return "P"
            default:
                return nil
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
            case .read:
                return String(localized: "Read")
            case .write:
                return String(localized: "Write")
        }
    }
}
