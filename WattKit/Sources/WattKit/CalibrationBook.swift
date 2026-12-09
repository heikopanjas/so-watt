import Foundation
import os

/// This chip's calibration, shared by the ``SamplingEngine`` (which raises peaks, `WK-13`) and the
/// ``CalibrationCoordinator`` (which stores new measurements). Every change is written to the calibration file.
public actor CalibrationBook {
    private static let logger = Logger(subsystem: "com.panjas.SoWatt", category: "calibration")

    private let store: CalibrationStore
    private let chip: String
    private var calibrations: [Processor: ProcessorCalibration]

    /// Loads the stored entries for this Mac's chip from the environment's calibration file.
    public init(environment: WattKitEnvironment) {
        let store = CalibrationStore(url: environment.calibrationURL)
        let chip = environment.chipName()
        self.store = store
        self.chip = chip
        self.calibrations = Dictionary(
            uniqueKeysWithValues: Processor.allCases.compactMap { processor in
                return store.calibration(of: processor, on: chip).map { (processor, $0) }
            })
    }

    /// The stored entry for `processor`, or `nil` when it has never been calibrated on this chip.
    public func calibration(of processor: Processor) -> ProcessorCalibration? {
        return self.calibrations[processor]
    }

    /// The processors without an entry on this chip, in display order. A failed calibration counts as an entry (`WK-14`).
    public var uncalibrated: [Processor] {
        return Processor.allCases.filter { self.calibrations[$0] == nil }
    }

    /// Stores `calibration` for `processor`. A failed save is logged and the entry is still used until the app quits.
    func record(_ calibration: ProcessorCalibration, of processor: Processor) -> Void {
        self.calibrations[processor] = calibration
        do {
            try self.store.save(calibration, of: processor, on: self.chip)
        }
        catch {
            Self.logger.error("Could not save the \(processor.label, privacy: .public) calibration: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Raises stored peaks that `measured` exceeds (`WK-13`) and returns the reports with power relative to the
    /// calibrated peaks (`WK-4`).
    func calibrated(_ measured: [Processor: ProcessorReport], at date: Date) -> [Processor: ProcessorReport] {
        var reports: [Processor: ProcessorReport] = [:]
        for (processor, report) in measured {
            if let raised = self.calibrations[processor]?.raised(by: report, at: date) {
                self.record(raised, of: processor)
            }

            reports[processor] = report.relative(to: self.calibrations[processor])
        }

        return reports
    }
}
