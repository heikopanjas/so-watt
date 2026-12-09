/// One processor's load over one sampling interval. `nil` means the counter is unavailable on this Mac, not that the
/// processor is idle.
struct ProcessorReading: Sendable, Equatable {
    /// A reading with every value unavailable.
    static let unavailable = ProcessorReading(utilizationPercent: nil, powerWatts: nil, clusters: [:])

    /// Share of the interval the processor was busy, 0–100.
    let utilizationPercent: Double?

    /// Power in watts.
    let powerWatts: Double?

    /// Readings for the processor's clusters, keyed by cluster name (`E` and `P` for the CPU); empty when it has none.
    let clusters: [String: ProcessorReading]
}
