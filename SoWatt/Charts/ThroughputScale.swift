import Foundation

/// The top of a throughput graph's scale (`NET-1`, `DSK-1`): the highest rate in the visible 60 s, rounded up to 1, 2 or
/// 5 × 10ⁿ bytes per second, so the caption does not change with every small peak; at least ``minimum``.
enum ThroughputScale {
    /// 1 kB/s: an idle interface or disk still gets a scale.
    static let minimum = 1_000.0

    static func bytesPerSecond(highest: Double) -> Double {
        guard highest > Self.minimum else {
            return Self.minimum
        }

        let magnitude = pow(10, floor(log10(highest)))
        for step in [1.0, 2.0, 5.0] where step * magnitude >= highest {
            return step * magnitude
        }

        return 10 * magnitude
    }
}
