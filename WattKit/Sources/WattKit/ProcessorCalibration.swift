import Foundation

/// The stored calibration for one processor on one chip.
public struct ProcessorCalibration: Sendable, Codable, Equatable {
    private enum CodingKeys: String, CodingKey {
        case peakPowerWatts
        case clusterPeakPowerWatts
        case updatedAt
    }

    /// The highest power measured on this processor, in watts; `nil` when calibration ran but could not measure power.
    /// Such an entry stops automatic calibration; only an explicit recalibration (Calibrate again in So, watt?) tries again.
    public let peakPowerWatts: Double?

    /// The highest power measured per cluster, keyed by cluster name; empty for processors without clusters.
    public let clusterPeakPowerWatts: [String: Double]

    /// When the entry was last measured or raised.
    public let updatedAt: Date

    public init(peakPowerWatts: Double?, clusterPeakPowerWatts: [String: Double], updatedAt: Date) {
        self.peakPowerWatts = peakPowerWatts
        self.clusterPeakPowerWatts = clusterPeakPowerWatts
        self.updatedAt = updatedAt
    }

    /// An entry recording that calibration could not measure power.
    public static func unavailable(at date: Date) -> ProcessorCalibration {
        return ProcessorCalibration(peakPowerWatts: nil, clusterPeakPowerWatts: [:], updatedAt: date)
    }

    /// This calibration with every peak raised to what `report` measured, or `nil` when nothing exceeds the stored peaks.
    /// Peaks are only raised, never created: an uncalibrated value stays uncalibrated, because an idle reading is no peak.
    public func raised(by report: ProcessorReport, at date: Date) -> ProcessorCalibration? {
        guard let peak = self.peakPowerWatts else {
            return nil
        }

        let raisedPeak = max(peak, report.powerWatts?.peak ?? 0)
        let raisedClusters = Dictionary(
            uniqueKeysWithValues: self.clusterPeakPowerWatts.map { name, clusterPeak in
                return (name, max(clusterPeak, report.clusters[name]?.powerWatts?.peak ?? 0))
            })
        guard raisedPeak != peak || raisedClusters != self.clusterPeakPowerWatts else {
            return nil
        }

        return ProcessorCalibration(peakPowerWatts: raisedPeak, clusterPeakPowerWatts: raisedClusters, updatedAt: date)
    }

    /// The peaks as text, for example `45.20 W (E 5.10 W, P 40.10 W)`, or `unavailable`.
    public var summary: String {
        let watts = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(2))
        guard let peak = self.peakPowerWatts else {
            return "unavailable"
        }

        let clusters = self.clusterPeakPowerWatts.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value.formatted(watts)) W" }
        if clusters.isEmpty == true {
            return "\(peak.formatted(watts)) W"
        }

        return "\(peak.formatted(watts)) W (\(clusters.joined(separator: ", ")))"
    }

    // Written out so an unavailable peak appears as null instead of being omitted, keeping the file shape fixed.
    public func encode(to encoder: any Encoder) throws -> Void {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.peakPowerWatts, forKey: .peakPowerWatts)
        try container.encode(self.clusterPeakPowerWatts, forKey: .clusterPeakPowerWatts)
        try container.encode(self.updatedAt, forKey: .updatedAt)
    }
}
