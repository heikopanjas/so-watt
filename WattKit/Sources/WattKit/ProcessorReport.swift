/// One processor's part of a ``Report``: peak and average over one report interval. A `nil` value means unavailable,
/// never 0 (`WK-6`).
public struct ProcessorReport: Sendable, Equatable {
    public let utilizationPercent: MetricValue?
    public let powerWatts: MetricValue?

    /// ``powerWatts`` relative to the calibrated peak power, 0–100; `nil` without a calibrated peak.
    public let powerPercentOfPeak: MetricValue?

    /// Reports for the processor's clusters, keyed by cluster name; empty when it has none.
    public let clusters: [String: ProcessorReport]

    public init(utilizationPercent: MetricValue?, powerWatts: MetricValue?, powerPercentOfPeak: MetricValue?, clusters: [String: ProcessorReport]) {
        self.utilizationPercent = utilizationPercent
        self.powerWatts = powerWatts
        self.powerPercentOfPeak = powerPercentOfPeak
        self.clusters = clusters
    }

    /// Aggregates one report interval's readings, without ``powerPercentOfPeak``; see ``relative(to:)``.
    /// A cluster missing from any reading is unavailable for the interval.
    public init(readings: [ProcessorReading]) {
        let clusterNames = Set(readings.flatMap(\.clusters.keys))
        let clusters = Dictionary(
            uniqueKeysWithValues: clusterNames.map { name in
                return (name, ProcessorReport(readings: readings.map { $0.clusters[name] ?? .unavailable }))
            })
        self.init(
            utilizationPercent: MetricValue(samples: readings.map(\.utilizationPercent)),
            powerWatts: MetricValue(samples: readings.map(\.powerWatts)),
            powerPercentOfPeak: nil,
            clusters: clusters
        )
    }

    /// This report with ``powerPercentOfPeak`` set for the processor and its clusters from `calibration`.
    public func relative(to calibration: ProcessorCalibration?) -> ProcessorReport {
        return self.relative(toPeak: calibration?.peakPowerWatts, clusterPeaks: calibration?.clusterPeakPowerWatts ?? [:])
    }

    private func relative(toPeak peak: Double?, clusterPeaks: [String: Double]) -> ProcessorReport {
        let clusters = Dictionary(
            uniqueKeysWithValues: self.clusters.map { name, cluster in
                return (name, cluster.relative(toPeak: clusterPeaks[name], clusterPeaks: [:]))
            })
        return ProcessorReport(
            utilizationPercent: self.utilizationPercent, powerWatts: self.powerWatts, powerPercentOfPeak: Self.percent(of: self.powerWatts, relativeTo: peak), clusters: clusters)
    }

    private static func percent(of power: MetricValue?, relativeTo peak: Double?) -> MetricValue? {
        guard let power else {
            return nil
        }

        guard let peak else {
            return nil
        }

        return MetricValue(peak: power.peak / peak * 100, average: power.average / peak * 100)
    }
}
