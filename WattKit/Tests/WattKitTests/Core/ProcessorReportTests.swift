import Foundation
import Testing

@testable import WattKit

struct ProcessorReportTests {
    private static func reading(_ utilization: Double, _ power: Double, clusters: [String: ProcessorReading] = [:]) -> ProcessorReading {
        return ProcessorReading(utilizationPercent: utilization, powerWatts: power, clusters: clusters)
    }

    @Test func aggregatesReadingsAndClusters() {
        let cluster = Self.reading(10, 1)
        let report = ProcessorReport(readings: [Self.reading(20, 2, clusters: ["E": cluster]), Self.reading(40, 4, clusters: ["E": cluster])])

        #expect(report.utilizationPercent == MetricValue(peak: 40, average: 30))
        #expect(report.powerWatts == MetricValue(peak: 4, average: 3))
        #expect(report.clusters["E"]?.powerWatts == MetricValue(peak: 1, average: 1))
        #expect(report.powerPercentOfPeak == nil)
    }

    @Test func clusterMissingFromAReadingIsUnavailable() {
        let report = ProcessorReport(readings: [Self.reading(20, 2, clusters: ["E": Self.reading(10, 1)]), Self.reading(40, 4)])

        #expect(report.clusters["E"]?.utilizationPercent == nil)
    }

    @Test func percentOfPeakForProcessorAndClusters() {
        let report = ProcessorReport(readings: [Self.reading(20, 2, clusters: ["E": Self.reading(10, 1), "P": Self.reading(30, 1)])])

        let relative = report.relative(to: .peaks(4, clusters: ["E": 2]))

        #expect(relative.powerPercentOfPeak == MetricValue(peak: 50, average: 50))
        #expect(relative.clusters["E"]?.powerPercentOfPeak == MetricValue(peak: 50, average: 50))
        #expect(relative.clusters["P"]?.powerPercentOfPeak == nil)
    }

    @Test func noCalibrationOrNoPowerHasNoPercent() {
        let report = ProcessorReport(readings: [ProcessorReading(utilizationPercent: 5, powerWatts: nil, clusters: [:])])

        #expect(report.relative(to: nil).powerPercentOfPeak == nil)
        #expect(report.relative(to: .peaks(4)).powerPercentOfPeak == nil)
    }
}
