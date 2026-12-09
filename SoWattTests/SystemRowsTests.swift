import CoreGraphics
import Foundation
import Testing
import WattKit

@testable import SoWatt

struct SystemRowsTests {
    private static func report(_ second: Int, memory: Double?, download: Double?) -> Report {
        let memoryReport = memory.map { MemoryReport(usedBytes: UInt64($0), totalBytes: 100, pressure: .normal, pressurePercent: 9) }
        let interfaces = [InterfaceReport(id: "en0", name: "Wi-Fi", downloadBytesPerSecond: download, uploadBytesPerSecond: nil)]
        return Report(timestamp: Date(timeIntervalSince1970: TimeInterval(second)), processors: [:], memory: memoryReport, interfaces: interfaces, disks: [], temperatures: [:])
    }

    @Test(arguments: [(0.0, 1_000.0), (999, 1_000), (1_001, 2_000), (2_000, 2_000), (2_500, 5_000), (7_000, 10_000), (12_000_000, 20_000_000), (55_000_000, 100_000_000)])
    func throughputScaleRoundsUpToOneTwoOrFive(highest: Double, scale: Double) {
        #expect(ThroughputScale.bytesPerSecond(highest: highest) == scale)
    }

    @Test func panelGrowsWithItsRows() {
        let base = PanelLayout.size(notchHeight: 38, rows: 4, showsCalibration: false)
        let more = PanelLayout.size(notchHeight: 38, rows: 7, showsCalibration: false)

        #expect(base.width == PanelLayout.width)
        #expect(base.height == 38 + PanelLayout.topPadding + 4 * PanelLayout.rowHeight + 3 * PanelLayout.rowSpacing + PanelLayout.bottomPadding)
        #expect(more.height - base.height == 3 * (PanelLayout.rowHeight + PanelLayout.rowSpacing))
    }

    /// Every row off keeps one row for the hint; calibration needs a few rows whatever is shown.
    @Test func panelKeepsRoomForTheHintAndCalibration() {
        let one = PanelLayout.size(notchHeight: 38, rows: 1, showsCalibration: false)
        let calibration = PanelLayout.size(notchHeight: 38, rows: PanelLayout.calibrationRows, showsCalibration: false)

        #expect(PanelLayout.size(notchHeight: 38, rows: 0, showsCalibration: false) == one)
        #expect(PanelLayout.size(notchHeight: 38, rows: 0, showsCalibration: true) == calibration)
        #expect(PanelLayout.size(notchHeight: 38, rows: 6, showsCalibration: true) == PanelLayout.size(notchHeight: 38, rows: 6, showsCalibration: false))
    }

    @Test func rowsComeFromTheReport() {
        let rows = PanelRows(report: Self.report(1, memory: 40, download: 100))

        #expect(rows.interfaces == [PanelRow(id: "en0", name: "Wi-Fi")])
        #expect(rows.disks.isEmpty)
    }

    @Test func systemValuesBecomeLinesWithGaps() {
        let reports = [Self.report(1, memory: 40, download: 100), Self.report(2, memory: nil, download: 300), Self.report(3, memory: 60, download: nil)]

        let memory = ChartData.points(of: .total, in: reports) { $0.memory?.usedPercent }

        #expect(memory.map(\.value) == [40, 60])
        #expect(memory.map(\.segment) == [0, 1])
        #expect(ChartData.maximum(in: reports, values: [{ $0.interfaces.first?.downloadBytesPerSecond }]) == 300)
        #expect(ChartData.maximum(in: [], values: [{ $0.memory?.usedPercent }]) == nil)
    }

    @Test func ratesAndSizesAreFormatted() {
        #expect(ValueFormat.rate(nil) == "–")
        #expect(ValueFormat.rate(12_300_000).hasSuffix("/s"))
        #expect(ValueFormat.rate(12_300_000).contains("12"))
        #expect(ValueFormat.rate(-5) == ValueFormat.rate(0))
        #expect(ValueFormat.rate(512).contains("0"))
        #expect(ValueFormat.rate(0).contains("Zero") == false)
        #expect(ValueFormat.memory(27_600_000_000).isEmpty == false)
        #expect(ValueFormat.fileSize(180_000_000_000).contains("180"))
    }

    @Test func pressureHasSymbolAndLabel() {
        let levels: [MemoryPressure?] = [.normal, .warning, .critical, nil]

        #expect(Set(levels.map(PressureStatus.symbol(for:))).count == 4)
        #expect(levels.map(PressureStatus.label(for:)) == ["Normal", "Warning", "Critical", "–"])
    }

    @Test func onlyTheCPUDrawsClusters() {
        #expect(ChartSeries.total.clusterName == nil)
        #expect(ChartSeries.all(hasClusters: true) == [.total, .efficiency, .performance])
        #expect(ChartSeries.all(hasClusters: false) == [.total])
    }

    @Test func temperaturesAreFormatted() {
        #expect(ValueFormat.temperature(nil) == "–")
        #expect(ValueFormat.temperature(67.4).isEmpty == false)
        #expect(ValueFormat.temperature(67.4) != "–")
    }
}
