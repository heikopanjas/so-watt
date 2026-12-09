/// One processor's load over one sampling interval. `nil` means the counter is unavailable on this Mac, not that the
/// processor is idle.
public struct ProcessorReading: Sendable, Equatable {
    /// A reading with every value unavailable.
    public static let unavailable = ProcessorReading(utilizationPercent: nil, powerWatts: nil, clusters: [:])

    /// Share of the interval the processor was busy, 0–100.
    public let utilizationPercent: Double?

    /// Power in watts.
    public let powerWatts: Double?

    /// Readings for the processor's clusters, keyed by cluster name (`E` and `P` for the CPU); empty when it has none.
    public let clusters: [String: ProcessorReading]

    public init(utilizationPercent: Double?, powerWatts: Double?, clusters: [String: ProcessorReading]) {
        self.utilizationPercent = utilizationPercent
        self.powerWatts = powerWatts
        self.clusters = clusters
    }
}
