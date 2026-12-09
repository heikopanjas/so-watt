import Testing

@testable import WattKit

struct ChannelPollerTests {
    @Test func returnsDeltasWithMeasuredInterval() async throws {
        let subscription = try IOReportSubscription(groups: ["PMP0"], api: FakeIOReport.underLoad())
        var poller = try ChannelPoller(subscription: subscription, interval: .milliseconds(2))

        let first = try await poller.next()
        let second = try await poller.next()

        #expect(first.channels.map(\.name) == ["ANE-FAST-AF-BW"])
        #expect(first.interval >= .milliseconds(2))
        #expect(second.interval > .zero)
    }

    @Test func restartsGridAfterFallingBehind() async throws {
        let subscription = try IOReportSubscription(groups: ["PMP0"], api: FakeIOReport.underLoad())
        var poller = try ChannelPoller(subscription: subscription, interval: .milliseconds(2))

        // Missing many grid points, as during sleep, must not make the following samples fire back to back. Restarted from
        // now, the grid needs two full intervals for two samples; replaying the missed points took about 0.1 ms.
        try await Task.sleep(for: .milliseconds(30))
        let clock = ContinuousClock()
        let start = clock.now
        let first = try await poller.next()
        _ = try await poller.next()

        #expect(first.interval >= .milliseconds(30))
        #expect(clock.now - start >= .milliseconds(4))
    }
}
