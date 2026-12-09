import Foundation
import Testing
import WattKit

/// Checks against the real counters. Not part of the coverage gate; run with `WATTKIT_HARDWARE_TESTS=1`.
@Suite(.tags(.hardware), .enabled(if: ProcessInfo.processInfo.environment["WATTKIT_HARDWARE_TESTS"] == "1"))
struct HardwareTests {
    private static func reading(_ processor: Processor) async throws -> ProcessorReading {
        let sampler = processor.makeSampler(aneStrategy: .maximum)
        let subscription = try IOReportSubscription(groups: sampler.groups, api: LiveIOReport())
        var poller = try ChannelPoller(subscription: subscription, interval: .milliseconds(100))
        let delta = try await poller.next()
        return sampler.reading(from: delta.channels, over: delta.interval)
    }

    @Test func aneHasResidencyAndPower() async throws {
        let reading = try await Self.reading(.ane)

        #expect(reading.utilizationPercent != nil)
        #expect(reading.powerWatts != nil)
    }

    @Test func cpuHasEfficiencyAndPerformanceClusters() async throws {
        let reading = try await Self.reading(.cpu)

        #expect(reading.utilizationPercent != nil)
        #expect(reading.powerWatts != nil)
        #expect(Set(reading.clusters.keys) == ["E", "P"])
    }

    @Test func gpuHasResidencyAndPower() async throws {
        let reading = try await Self.reading(.gpu)

        #expect(reading.utilizationPercent != nil)
        #expect(reading.powerWatts != nil)
    }
}
