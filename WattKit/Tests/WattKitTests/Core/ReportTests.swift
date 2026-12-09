import Foundation
import Testing

@testable import WattKit

struct ReportTests {
    private static let cpu = ProcessorReport(utilizationPercent: MetricValue(peak: 23, average: 20), powerWatts: nil, powerPercentOfPeak: nil, clusters: [:])
    private static let ane = ProcessorReport(utilizationPercent: MetricValue(peak: 72.5, average: 41.25), powerWatts: nil, powerPercentOfPeak: nil, clusters: [:])

    private let report = Report(timestamp: Date(timeIntervalSince1970: 1_796_800_000), processors: [.ane: Self.ane, .cpu: Self.cpu])

    @Test func keepsEachSampledProcessor() {
        #expect(self.report.cpu == Self.cpu)
        #expect(self.report.ane == Self.ane)
        #expect(self.report.gpu == nil)
    }

    @Test func processorsInDisplayOrderWithoutUnsampledOnes() {
        #expect(self.report.processors.map(\.processor) == [.cpu, .ane])
        #expect(self.report.processors.map(\.report) == [Self.cpu, Self.ane])
    }
}
