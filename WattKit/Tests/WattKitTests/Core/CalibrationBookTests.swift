import Foundation
import Testing

@testable import WattKit

struct CalibrationBookTests {
    private static func power(_ peak: Double, average: Double) -> ProcessorReport {
        return ProcessorReport(utilizationPercent: nil, powerWatts: MetricValue(peak: peak, average: average), powerPercentOfPeak: nil, clusters: [:])
    }

    @Test func loadsStoredEntriesForThisChip() async throws {
        let url = URL.temporaryCalibrationFile()
        try CalibrationStore(url: url).save(.peaks(30), of: .cpu, on: WattKitEnvironment.fakeChip)
        try CalibrationStore(url: url).save(.peaks(9), of: .gpu, on: "Other Chip")

        let book = CalibrationBook(environment: .fake(calibrationURL: url))

        #expect(await book.calibration(of: .cpu)?.peakPowerWatts == 30)
        #expect(await book.calibration(of: .gpu) == nil)
        #expect(await book.uncalibrated == [.gpu, .ane])
    }

    @Test func recordStoresTheEntry() async {
        let url = URL.temporaryCalibrationFile()
        let book = CalibrationBook(environment: .fake(calibrationURL: url))

        await book.record(.peaks(5), of: .ane)

        #expect(await book.calibration(of: .ane)?.peakPowerWatts == 5)
        #expect(CalibrationStore(url: url).calibration(of: .ane, on: WattKitEnvironment.fakeChip)?.peakPowerWatts == 5)
    }

    @Test func failedSaveKeepsTheEntryInMemory() async throws {
        let book = CalibrationBook(environment: .fake(calibrationURL: try .unwritableCalibrationFile()))

        await book.record(.peaks(5), of: .ane)

        #expect(await book.calibration(of: .ane)?.peakPowerWatts == 5)
    }

    @Test func calibratedRaisesPeaksAndAddsPercent() async {
        let url = URL.temporaryCalibrationFile()
        let book = CalibrationBook(environment: .fake(calibrationURL: url))
        await book.record(.peaks(10), of: .gpu)

        let reports = await book.calibrated([.gpu: Self.power(20, average: 5), .ane: Self.power(1, average: 1)], at: Date())

        #expect(reports[.gpu]?.powerPercentOfPeak == MetricValue(peak: 100, average: 25))
        #expect(reports[.ane]?.powerPercentOfPeak == nil)
        #expect(await book.calibration(of: .gpu)?.peakPowerWatts == 20)
        #expect(CalibrationStore(url: url).calibration(of: .gpu, on: WattKitEnvironment.fakeChip)?.peakPowerWatts == 20)
        #expect(await book.calibration(of: .ane) == nil)
    }
}
