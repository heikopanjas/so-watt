import Testing
import WattKit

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
}
