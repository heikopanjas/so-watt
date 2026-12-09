import Foundation
import Testing
import WattKit

@testable import SoWatt

struct CalibrationDetailTests {
    private static let calibrated = ProcessorCalibration(peakPowerWatts: 42, clusterPeakPowerWatts: [:], updatedAt: Date(timeIntervalSince1970: 0))
    private static let unmeasurable = ProcessorCalibration(peakPowerWatts: nil, clusterPeakPowerWatts: [:], updatedAt: Date(timeIntervalSince1970: 0))

    private static func status(_ steps: [CalibrationProgress]) -> CalibrationStatus {
        var status = CalibrationStatus()
        for step in steps {
            status.apply(step)
        }

        return status
    }

    @Test func showsTheStoredPeak() {
        #expect(CalibrationDetail.text(for: .cpu, calibration: Self.calibrated, status: CalibrationStatus()) == ValueFormat.power(42))
    }

    @Test func showsMissingAndUnmeasurableEntries() {
        #expect(CalibrationDetail.text(for: .gpu, calibration: nil, status: CalibrationStatus()) == "Not calibrated")
        #expect(CalibrationDetail.text(for: .ane, calibration: Self.unmeasurable, status: CalibrationStatus()) == "Could not be measured")
    }

    @Test func showsProgressForTheProcessorUnderLoad() {
        let status = Self.status([.measuring(.gpu)])

        #expect(CalibrationDetail.text(for: .gpu, calibration: Self.calibrated, status: status) == "Measuring…")
        #expect(CalibrationDetail.text(for: .cpu, calibration: Self.calibrated, status: status) == ValueFormat.power(42))
    }

    @Test func failedRunKeepsTheEarlierPeak() {
        let status = Self.status([.measuring(.cpu), .failed(.cpu), .finished])

        #expect(CalibrationDetail.text(for: .cpu, calibration: Self.calibrated, status: status) == "Failed, keeps \(ValueFormat.power(42))")
        #expect(CalibrationDetail.text(for: .cpu, calibration: Self.unmeasurable, status: status) == "Failed")
    }

    @Test func uncalibratedProcessorWaitsForItsTurn() {
        let status = Self.status([.measuring(.cpu)])

        #expect(CalibrationDetail.text(for: .ane, calibration: nil, status: status) == "Waiting")
        #expect(CalibrationDetail.text(for: .gpu, calibration: Self.calibrated, status: status) == ValueFormat.power(42))
    }
}
