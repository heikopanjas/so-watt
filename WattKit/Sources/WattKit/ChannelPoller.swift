/// Samples an IOReport subscription on a fixed time grid and returns each step's channel deltas.
///
/// Not `Sendable`, like the subscription it owns: use it within one task.
public struct ChannelPoller {
    private let subscription: IOReportSubscription
    private let interval: Duration
    private let clock = ContinuousClock()
    private var previous: IOReportSubscription.Snapshot
    private var previousTime: ContinuousClock.Instant
    private var deadline: ContinuousClock.Instant

    /// Takes the first sample immediately; ``next()`` returns the change from there.
    public init(subscription: IOReportSubscription, interval: Duration) throws {
        self.subscription = subscription
        self.interval = interval
        self.previous = try subscription.sample()
        self.previousTime = self.clock.now
        self.deadline = self.previousTime
    }

    /// Waits for the next grid point and returns the channel deltas since the previous one, with the measured time between them.
    public mutating func next() async throws -> (channels: [ChannelSample], interval: Duration) {
        // Sleeping until a fixed deadline, rather than for a fixed duration, keeps the grid from drifting.
        self.deadline = self.deadline.advanced(by: self.interval)
        try await self.clock.sleep(until: self.deadline)

        let current = try self.subscription.sample()
        let now = self.clock.now
        let channels = try self.subscription.delta(from: self.previous, to: current)
        let interval = now - self.previousTime
        self.previous = current
        self.previousTime = now
        return (channels, interval)
    }
}
