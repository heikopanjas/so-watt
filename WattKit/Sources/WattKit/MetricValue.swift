/// A metric over one report interval: the highest sample and the mean of all samples.
///
/// Showing the peak keeps short bursts visible that the average would smooth away.
public struct MetricValue: Sendable, Equatable {
    public let peak: Double
    public let average: Double

    public init(peak: Double, average: Double) {
        self.peak = peak
        self.average = average
    }

    /// Aggregates the samples of one interval; `nil` when there are none or any sample is unavailable.
    public init?(samples: [Double?]) {
        let values = samples.compactMap { $0 }
        guard let peak = values.max() else {
            return nil
        }

        guard values.count == samples.count else {
            return nil
        }

        self.init(peak: peak, average: values.reduce(0, +) / Double(values.count))
    }
}
