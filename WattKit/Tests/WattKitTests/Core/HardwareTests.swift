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
            makeSystemAPI: live.makeSystemAPI,
            chipName: live.chipName,
            calibrationURL: .temporaryCalibrationFile(),
            calibrationDuration: live.calibrationDuration,
            sampleInterval: live.sampleInterval
        )
        var reports = SamplingEngine(environment: environment, book: CalibrationBook(environment: environment), processors: Processor.allCases).makeAsyncIterator()

        let report = try #require(try await reports.next())

        #expect(report.cpu?.utilizationPercent != nil)
        #expect(report.cpu?.powerWatts != nil)
        #expect(Set(report.cpu?.clusters.keys ?? [:].keys) == ["E", "P"])
        #expect(report.gpu?.utilizationPercent != nil)
        #expect(report.gpu?.powerWatts != nil)
        #expect(report.ane?.utilizationPercent != nil)
    }

    /// The system sensors against what macOS's own tools report.
    @Test func systemSensorsMatchTheSystemTools() throws {
        let sampler = SystemSampler(api: LiveSystem())
        let reading = sampler.sample(at: .now)

        let memory = try #require(reading.memory)
        #expect(memory.totalBytes == ProcessInfo.processInfo.physicalMemory)
        #expect(memory.usedPercent > 1)
        #expect(memory.usedPercent <= 100)
        #expect(memory.pressure != nil)
        // The hottest CPU and GPU sensors are plausible die temperatures.
        for processor in [Processor.cpu, .gpu] {
            let temperature = try #require(reading.temperatures[processor])
            #expect(temperature > 20)
            #expect(temperature < 110)
        }

        let pressurePercent = try #require(memory.pressurePercent)
        #expect(pressurePercent >= 0)
        #expect(pressurePercent <= 100)

        let builtIn = try #require(reading.disks.first)
        #expect(builtIn.usedBytes != nil)
        #expect(builtIn.totalBytes != nil)

        // Byte counters against `netstat -ibn` for every listed interface; traffic between the two reads is small. Apps get
        // the counters in 1 KiB steps (netstat sees exact values), so ours may be up to 1 KiB lower.
        let output = Pipe()
        let netstat = Process()
        netstat.executableURL = URL(filePath: "/usr/sbin/netstat")
        netstat.arguments = ["-ibn"]
        netstat.standardOutput = output
        try netstat.run()
        netstat.waitUntilExit()
        let lines = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).split(separator: "\n")
        let counters = try #require(InterfaceCounterParser.counters(in: LiveSystem().interfaceList()))
        let interfaces = InterfaceSelection.select(ports: LiveSystem().hardwarePorts(), addresses: LiveSystem().interfaceAddresses())
        for interface in interfaces {
            let fields = try #require(lines.first { $0.hasPrefix(interface.bsdName + " ") && $0.contains("<Link#") }).split(separator: " ")
            let received = try #require(UInt64(fields[fields.count - 5]))
            let measured = try #require(counters[interface.index]).received
            #expect(measured + 1024 > received)
            #expect(measured < received + 50_000_000)
        }
    }
}
