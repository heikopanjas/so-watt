import Foundation
import Testing

@testable import WattKit

/// Checks against the real counters. Not part of the coverage gate; run with `WATTKIT_HARDWARE_TESTS=1`.
@Suite(.tags(.hardware), .enabled(if: ProcessInfo.processInfo.environment["WATTKIT_HARDWARE_TESTS"] == "1"))
struct HardwareTests {
    private static func reading(_ processor: Processor) async throws -> ProcessorReading {
        let sampler = processor.makeSampler(aneStrategy: .maximum)
        let subscription = try IOReportSubscription(groups: sampler.groups, api: LiveIOReport(), including: sampler.reads(group:subgroup:name:))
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

    /// The live engine for one report (about 1 s), with a throwaway calibration file instead of the app's.
    @Test func engineReportsLiveValues() async throws {
        let live = WattKitEnvironment.live
        let environment = WattKitEnvironment(
            makeIOReportAPI: live.makeIOReportAPI,
            makeLoadGenerator: live.makeLoadGenerator,
            chipName: live.chipName,
            calibrationURL: .temporaryCalibrationFile(),
            calibrationDuration: live.calibrationDuration,
            sampleInterval: live.sampleInterval
        )
        var reports = SamplingEngine(environment: environment, book: CalibrationBook(environment: environment)).makeAsyncIterator()

        let report = try #require(try await reports.next())

        #expect(report.cpu?.utilizationPercent != nil)
        #expect(report.cpu?.powerWatts != nil)
        #expect(Set(report.cpu?.clusters.keys ?? [:].keys) == ["E", "P"])
        #expect(report.gpu?.utilizationPercent != nil)
        #expect(report.gpu?.powerWatts != nil)
        #expect(report.ane?.utilizationPercent != nil)
    }
}
