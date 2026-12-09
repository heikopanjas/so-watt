import Foundation
import Testing

@testable import WattKit

struct ProcessorCalibrationTests {
    private static func report(power: Double?, clusters: [String: Double?] = [:]) -> ProcessorReport {
        let clusterReports = clusters.mapValues { watts in
            return ProcessorReport(utilizationPercent: nil, powerWatts: watts.map { MetricValue(peak: $0, average: $0) }, powerPercentOfPeak: nil, clusters: [:])
        }
        return ProcessorReport(utilizationPercent: nil, powerWatts: power.map { MetricValue(peak: $0, average: $0) }, powerPercentOfPeak: nil, clusters: clusterReports)
    }

    @Test func higherTotalRaisesPeak() throws {
        let raised = try #require(ProcessorCalibration.peaks(2).raised(by: Self.report(power: 3), at: Date()))

        #expect(raised.peakPowerWatts == 3)
    }

    @Test func higherClusterRaisesOnlyThatCluster() throws {
        let calibration = ProcessorCalibration.peaks(10, clusters: ["E": 1, "P": 8])

        let raised = try #require(calibration.raised(by: Self.report(power: 5, clusters: ["E": 2]), at: Date()))

        #expect(raised.peakPowerWatts == 10)
        #expect(raised.clusterPeakPowerWatts == ["E": 2, "P": 8])
    }

    @Test(arguments: [nil, 1.0])
    func nothingHigherKeepsCalibration(power: Double?) {
        let calibration = ProcessorCalibration.peaks(2, clusters: ["E": 1])

        #expect(calibration.raised(by: Self.report(power: power, clusters: ["E": nil]), at: Date()) == nil)
    }

    @Test func unavailablePeakIsNeverRaised() {
        #expect(ProcessorCalibration.unavailable(at: Date()).raised(by: Self.report(power: 100), at: Date()) == nil)
    }

    @Test func summaryListsClusters() {
        #expect(ProcessorCalibration.peaks(2).summary.hasSuffix(" W"))
        #expect(ProcessorCalibration.peaks(10, clusters: ["P": 8, "E": 1]).summary.contains("(E "))
        #expect(ProcessorCalibration.unavailable(at: Date()).summary == "unavailable")
    }
}
