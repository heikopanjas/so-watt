/// Turns cumulative byte counters into rates (`WK-17`): the change since the previous call, divided by the time between
/// the two calls. A key seen for the first time or a counter that went backwards (a reset, an interface re-added) gives
/// `nil`, never a negative or bogus rate. A reading that could not be taken is simply not passed in, so the next rate
/// spans both intervals and stays correct.
struct ThroughputMeter {
    /// Two cumulative counters, for example bytes received and sent, or read and written.
    struct Counters: Equatable {
        let first: UInt64
        let second: UInt64
    }

    /// Bytes per second for each counter.
    struct Rates: Equatable {
        let first: Double?
        let second: Double?
    }

    private var previous: [String: Counters] = [:]
    private var previousTime: ContinuousClock.Instant?

    /// Rates for every key in `counters`, read at `now`. Keys missing from `counters` are forgotten.
    mutating func rates(_ counters: [String: Counters], at now: ContinuousClock.Instant) -> [String: Rates] {
        defer {
            self.previous = counters
            self.previousTime = now
        }

        guard let previousTime = self.previousTime else {
            return counters.mapValues { _ in Rates(first: nil, second: nil) }
        }

        let seconds = Self.seconds(now - previousTime)
        var rates: [String: Rates] = [:]
        for (key, current) in counters {
            rates[key] = Self.rates(from: self.previous[key], to: current, over: seconds)
        }

        return rates
    }

    private static func seconds(_ duration: Duration) -> Double {
        return Double(duration.components.seconds) + Double(duration.components.attoseconds) * 1e-18
    }

    private static func rates(from previous: Counters?, to current: Counters, over seconds: Double) -> Rates {
        guard let previous else {
            return Rates(first: nil, second: nil)
        }

        guard seconds > 0 else {
            return Rates(first: nil, second: nil)
        }

        return Rates(first: Self.rate(from: previous.first, to: current.first, over: seconds), second: Self.rate(from: previous.second, to: current.second, over: seconds))
    }

    private static func rate(from previous: UInt64, to current: UInt64, over seconds: Double) -> Double? {
        guard current >= previous else {
            return nil
        }

        return Double(current - previous) / seconds
    }
}
