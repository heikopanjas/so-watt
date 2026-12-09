/// Turns one interval's IOReport channel deltas into one processor's reading.
///
/// Each processor has one sampler, so adding a processor does not touch the CLI.
public protocol ProcessorSampler: Sendable {
    /// The processor this sampler measures.
    var processor: Processor { get }

    /// The IOReport groups the sampler reads. Groups missing on a Mac are skipped when subscribing.
    var groups: [String] { get }

    /// Computes the reading for `interval`, the measured time between the two samples behind `delta`.
    func reading(from delta: [ChannelSample], over interval: Duration) -> ProcessorReading
}
