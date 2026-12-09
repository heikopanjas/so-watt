import Foundation
import Testing
import WattKit

@testable import SoWatt

struct ChartDataTests {
    private static func date(_ second: Int) -> Date {
        return Date(timeIntervalSince1970: TimeInterval(second))
    }

    private static func report(_ second: Int, load: Double?, power: Double?, clusters: [String: ProcessorReport] = [:]) -> Report {
        let cpu = ProcessorReport(
            utilizationPercent: load.map { MetricValue(peak: $0, average: $0) }, powerWatts: power.map { MetricValue(peak: $0, average: $0) }, powerPercentOfPeak: nil,
            clusters: clusters)
        return Report(timestamp: Self.date(second), processors: [.cpu: cpu])
    }

    @Test func gapsSplitSegmentsAndAreNeverZero() {
        let points = ChartData.segmented(.total, [(Self.date(1), 10), (Self.date(2), 20), (Self.date(3), nil), (Self.date(4), 30), (Self.date(5), 40)])

        #expect(points.map(\.value) == [10, 20, 30, 40])
        #expect(points.map(\.segment) == [0, 0, 1, 1])
        #expect(points.allSatisfy { $0.isIsolated == false })
    }

    @Test func timeGapBreaksTheLine() {
        let points = ChartData.segmented(.total, [(Self.date(1), 10), (Self.date(2), 20), (Self.date(40), 30), (Self.date(41), 40)])

        #expect(points.map(\.segment) == [0, 0, 1, 1])
    }

    @Test func loneValueBetweenGapsIsIsolated() {
        let points = ChartData.segmented(.total, [(Self.date(1), nil), (Self.date(2), 5), (Self.date(3), nil), (Self.date(4), nil)])

        #expect(points == [ChartPoint(series: .total, segment: 0, date: Self.date(2), value: 5, isIsolated: true)])
    }

    @Test func allUnavailableDrawsNothing() {
        #expect(ChartData.segmented(.total, [(Self.date(1), nil), (Self.date(2), nil)]).isEmpty)
    }

    @Test func cpuDrawsTotalAndClusters() {
        let cluster = ProcessorReport(utilizationPercent: MetricValue(peak: 7, average: 7), powerWatts: nil, powerPercentOfPeak: nil, clusters: [:])
        let reports = [Self.report(1, load: 30, power: 2, clusters: ["E": cluster])]

        let points = ChartData.points(of: .load, for: .cpu, series: ChartSeries.allCases, in: reports)

        // Read and write are disk lines; a processor has no value for them.

        #expect(points.map(\.series) == [.total, .efficiency])
        #expect(points.map(\.value) == [30, 7])
    }

    @Test func missingProcessorIsUnavailable() {
        let reports = [Self.report(1, load: 30, power: 2)]

        #expect(ChartData.points(of: .power, for: .gpu, series: [.total], in: reports).isEmpty)
        #expect(ChartData.latest(of: .power, for: .ane, in: reports) == nil)
    }

    @Test func latestIsTheNewestPeak() {
        let reports = [Self.report(1, load: 30, power: 2), Self.report(2, load: 45, power: nil)]

        #expect(ChartData.latest(of: .load, for: .cpu, in: reports) == 45)
        #expect(ChartData.latest(of: .power, for: .cpu, in: reports) == nil)
        #expect(ChartData.latest(of: .load, for: .cpu, in: []) == nil)
    }

    @Test func seriesPerProcessor() {
        #expect(ChartSeries.all(hasClusters: true) == [.total, .efficiency, .performance])
        #expect(ChartSeries.all(hasClusters: false) == [.total])
        #expect(ChartSeries.allCases.map(\.clusterName) == [nil, "E", "P", nil, nil])
    }

    @Test func powerScaleIsCalibratedPeakOrHighestSeen() {
        #expect(PowerScale.watts(calibratedPeak: 45, highestSeen: 60) == 45)
        #expect(PowerScale.watts(calibratedPeak: nil, highestSeen: 12.5) == 12.5)
        #expect(PowerScale.watts(calibratedPeak: nil, highestSeen: 0.2) == PowerScale.minimumWatts)
    }

    @Test func valuesAreFormattedAndMissingOnesReadDash() {
        #expect(ValueFormat.load(nil) == "–")
        #expect(ValueFormat.power(nil) == "–")
        #expect(ValueFormat.load(23.4).contains("23"))
        #expect(ValueFormat.power(4.21).contains("W"))
    }
}
