import Testing

@testable import WattKit

/// Runs the real IOReport forwarding calls on groups every Apple silicon Mac has. No ANE activity needed.
struct LiveIOReportTests {
    @Test func listsAllChannels() {
        #expect(LiveIOReport().copyAllChannels() != nil)
    }

    @Test func samplesSimpleAndStateChannels() throws {
        let subscription = try IOReportSubscription(groups: ["Energy Model", "CPU Stats"], api: LiveIOReport())
        let channels = try subscription.delta(from: try subscription.sample(), to: try subscription.sample())

        #expect(channels.contains { $0.group == "Energy Model" && $0.unit.isEmpty == false })
        #expect(
            channels.contains { channel in
                if case .states(let states) = channel.value {
                    return states.first?.name.isEmpty == false
                }

                return false
            })
    }
}
