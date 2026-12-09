import Foundation
import Testing

@testable import WattKit

struct PowerCalibratorTests {
    private static func calibrator(
        _ processor: Processor, ioReport: @escaping @Sendable () -> any IOReportAPI = { return FakeIOReport.underLoad() }, loadFails: Bool = false
    ) -> PowerCalibrator {
        return PowerCalibrator(
            makeIOReportAPI: ioReport,
            sampler: processor.makeSampler(aneStrategy: .maximum),
            makeLoadGenerator: { return FakeLoadGenerator(fails: loadFails) },
            duration: .milliseconds(5),
            sampleInterval: .milliseconds(1)
        )
    }

    @Test func measuresTotalAndClusterPeaks() async throws {
        let calibration = try await Self.calibrator(.cpu).measure(at: Date())

        let peak = try #require(calibration.peakPowerWatts)
        #expect(peak > 0)
        #expect(Set(calibration.clusterPeakPowerWatts.keys) == ["E", "P"])
    }

    @Test func clustersWithoutPowerAreLeftOut() async throws {
        let ioReport: @Sendable () -> any IOReportAPI = {
            return FakeIOReport(groups: [
                "CPU Stats": [FakeIOReport.states(group: "CPU Stats", subgroup: "CPU Core Performance States", name: "PCPU000", states: [("IDLE", 1), ("V0", 1)])],
                "Energy Model": [
                    FakeIOReport.simple(group: "Energy Model", name: "CPU Energy", unit: "mJ", value: 100),
                    FakeIOReport.simple(group: "Energy Model", name: "EACC_CPU", unit: "mJ", value: 0)
                ]
            ])
        }

        let calibration = try await Self.calibrator(.cpu, ioReport: ioReport).measure(at: Date())

        #expect(calibration.clusterPeakPowerWatts.isEmpty)
    }

    @Test func noPowerIsUnavailable() async {
        await #expect(throws: CalibrationError.powerUnavailable) {
            try await Self.calibrator(.ane, ioReport: { return FakeIOReport.withoutEnergy() }).measure(at: Date())
        }
    }

    @Test func loadFailureIsReported() async {
        await #expect(throws: FakeLoadGenerator.Failure()) {
            try await Self.calibrator(.gpu, loadFails: true).measure(at: Date())
        }
    }
}
