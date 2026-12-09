import Foundation
import Testing
import WattKit

@testable import SoWatt

struct CalibrationStatusTests {
    private static let peak = ProcessorCalibration(peakPowerWatts: 42, clusterPeakPowerWatts: [:], updatedAt: Date(timeIntervalSince1970: 0))

    @Test func idleAtStart() {
        let status = CalibrationStatus()

        #expect(status.isRunning == false)
        #expect(status.measuring == nil)
        #expect(status.outcomes.isEmpty)
    }

    @Test func followsARun() {
        var status = CalibrationStatus()

        status.apply(.measuring(.cpu))
        #expect(status.isRunning == true)
        #expect(status.measuring == .cpu)

        status.apply(.measured(.cpu, Self.peak))
        status.apply(.measuring(.gpu))
        status.apply(.failed(.gpu))
        status.apply(.finished)

        #expect(status.isRunning == false)
        #expect(status.measuring == nil)
        #expect(status.outcomes == [.cpu: .measured(Self.peak), .gpu: .failed])
    }

    @Test func newRunForgetsTheLastRunsOutcomes() {
        var status = CalibrationStatus()
        status.apply(.measuring(.cpu))
        status.apply(.failed(.cpu))
        status.apply(.finished)

        status.apply(.measuring(.ane))

        #expect(status.outcomes.isEmpty)
        #expect(status.measuring == .ane)
    }
}
