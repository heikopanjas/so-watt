import Foundation
import Testing

@testable import WattKit

struct SamplingEngineTests {
    private static func firstReport(_ environment: WattKitEnvironment, book: CalibrationBook? = nil) async throws -> Report {
        var reports = SamplingEngine(environment: environment, book: book ?? CalibrationBook(environment: environment), processors: Processor.allCases).makeAsyncIterator()
        return try #require(try await reports.next())
    }

    @Test func reportsEveryProcessor() async throws {
        let report = try await Self.firstReport(.fake())

        #expect(report.processors.map(\.processor) == [.cpu, .gpu, .ane])
        #expect(report.cpu?.utilizationPercent != nil)
        #expect(Set(report.cpu?.clusters.keys ?? [:].keys) == ["E", "P"])
        #expect(report.gpu?.powerWatts != nil)
        #expect(report.ane?.utilizationPercent != nil)
        #expect(report.memory?.pressure == .normal)
        #expect(report.memory?.pressurePercent == 9)
        #expect(report.interfaces.map(\.id) == ["en0"])
        #expect(report.disks.map(\.id) == ["disk0"])
        #expect(report.temperatures == [.cpu: 55, .gpu: 42])
    }

    /// A processor left out is neither sampled nor reported (`UI-15d`).
    @Test func samplesOnlyTheChosenProcessors() async throws {
        let environment = WattKitEnvironment.fake()
        var reports = SamplingEngine(environment: environment, book: CalibrationBook(environment: environment), processors: [.cpu, .gpu]).makeAsyncIterator()
        let report = try #require(try await reports.next())

        #expect(report.processors.map(\.processor) == [.cpu, .gpu])
        #expect(report.ane == nil)
    }

    /// With every processor row hidden, the system sensors still report.
    @Test func reportsTheSystemWithoutProcessors() async throws {
        let environment = WattKitEnvironment.fake()
        var reports = SamplingEngine(environment: environment, book: CalibrationBook(environment: environment), processors: []).makeAsyncIterator()
        let report = try #require(try await reports.next())

        #expect(report.processors.isEmpty)
        #expect(report.memory?.pressure == .normal)
        #expect(report.interfaces.map(\.id) == ["en0"])
    }

    @Test func keepsSamplingAcrossReports() async throws {
        let environment = WattKitEnvironment.fake()
        var reports = SamplingEngine(environment: environment, book: CalibrationBook(environment: environment), processors: Processor.allCases).makeAsyncIterator()

        let first = try #require(try await reports.next())
        let second = try #require(try await reports.next())

        #expect(second.timestamp > first.timestamp)
        #expect(second.gpu?.utilizationPercent != nil)
    }

    /// The app iterates from its main-actor model; sampling must not need anything else from it.
    @MainActor @Test func iteratesFromTheMainActor() async throws {
        let environment = WattKitEnvironment.fake()
        var received: [Report] = []
        for try await report in SamplingEngine(environment: environment, book: CalibrationBook(environment: environment), processors: Processor.allCases) {
            received.append(report)
            if received.count == 2 {
                break
            }
        }

        #expect(received.count == 2)
    }

    @Test func keepsReportingDuringCalibration() async throws {
        let environment = WattKitEnvironment.fake()
        let book = CalibrationBook(environment: environment)
        let coordinator = CalibrationCoordinator(environment: environment, book: book)
        var reports = SamplingEngine(environment: environment, book: book, processors: Processor.allCases).makeAsyncIterator()

        async let calibration: Void = coordinator.calibrateMissing()
        let report = try #require(try await reports.next())
        await calibration

        #expect(report.cpu?.utilizationPercent != nil)
        #expect(await book.uncalibrated.isEmpty)
    }

    @Test func powerIsRelativeToCalibration() async throws {
        let environment = WattKitEnvironment.fake()
        let book = CalibrationBook(environment: environment)
        await book.record(.peaks(1), of: .gpu)

        let report = try await Self.firstReport(environment, book: book)

        // The measured power exceeds the stored 1 W, so the peak is raised to it and the report reads 100 %.
        #expect(report.gpu?.powerPercentOfPeak?.peak == 100)
        #expect(report.cpu?.powerPercentOfPeak == nil)
        #expect(try #require(await book.calibration(of: .gpu)?.peakPowerWatts) > 1)
    }

    @Test func missingGroupsAreUnavailable() async throws {
        let report = try await Self.firstReport(.fake(ioReport: { return FakeIOReport.withoutEnergy() }))

        #expect(report.cpu?.utilizationPercent == nil)
        #expect(report.cpu?.powerWatts == nil)
        #expect(report.gpu?.utilizationPercent == nil)
        #expect(report.ane?.utilizationPercent != nil)
        #expect(report.ane?.powerWatts == nil)
    }

    @Test func failsWithoutAnyGroup() async {
        let environment = WattKitEnvironment.fake(ioReport: { return FakeIOReport(groups: [:]) })
        let engine = SamplingEngine(environment: environment, book: CalibrationBook(environment: environment), processors: Processor.allCases)

        await #expect(throws: IOReportError.self) {
            for try await _ in engine {}
        }
    }
}
