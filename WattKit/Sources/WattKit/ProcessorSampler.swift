/// Turns one interval's IOReport channel deltas into one processor's reading.
///
/// Each processor has one sampler, so adding a processor does not touch the engine.
protocol ProcessorSampler: Sendable {
    /// The processor this sampler measures.
    var processor: Processor { get }

    /// The IOReport groups the sampler reads. Groups missing on a Mac are skipped when subscribing.
    var groups: [String] { get }

    /// Whether the sampler uses this channel. Only these channels are subscribed, which keeps sampling cheap.
    func reads(group: String, subgroup: String, name: String) -> Bool

    /// Computes the reading for `interval`, the measured time between the two samples behind `delta`.
    func reading(from delta: [ChannelSample], over interval: Duration) -> ProcessorReading
}
