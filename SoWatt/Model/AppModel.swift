import Foundation
import Observation
import WattKit
import os

/// The app's state: the last 60 seconds of reports and the calibration status. It owns sampling and calibration, so both
/// run for the app's lifetime and no view can cancel them (`WK-16`, `UI-16a`).
@MainActor
@Observable
final class AppModel {
    private static let logger = Logger(subsystem: "com.panjas.SoWatt", category: "sampling")

    /// Wait before sampling again after IOReport failed, so a lasting failure does not spin.
    private static let restartDelay: Duration = .seconds(1)

    private(set) var history = History()
    private(set) var calibrationStatus = CalibrationStatus()

    /// The top of each processor's power graph, in W (`UI-8`, `UI-17`).
    private(set) var powerScales: [Processor: Double] = [:]

    /// The stored calibration of each processor, for the settings window (`UI-15a`). Refreshed with every report, so
    /// raised peaks and new calibrations show up within a second.
    private(set) var calibrations: [Processor: ProcessorCalibration] = [:]

    private let engine: SamplingEngine
    private let coordinator: CalibrationCoordinator
    private let book: CalibrationBook
    private var highestPower: [Processor: Double] = [:]

    init(environment: WattKitEnvironment) {
        let book = CalibrationBook(environment: environment)
        self.engine = SamplingEngine(environment: environment, book: book)
        self.coordinator = CalibrationCoordinator(environment: environment, book: book)
        self.book = book
    }

    /// Starts sampling and follows calibration progress. Call once, at launch.
    func start() -> Void {
        Task {
            await self.sample()
        }
        Task {
            await self.followCalibration()
        }
    }

    /// Calibrates the processors without an entry on this chip (first launch, `UI-16`).
    func calibrateMissing() -> Void {
        Task {
            await self.coordinator.calibrateMissing()
        }
    }

    /// Calibrates every processor again (Calibrate again, `UI-15a`).
    func calibrateAll() -> Void {
        Task {
            await self.coordinator.calibrateAll()
        }
    }

    private func sample() async -> Void {
        while Task.isCancelled == false {
            do {
                for try await report in self.engine {
                    self.history.append(report)
                    await self.updatePowerScales(with: report)
                }
            }
            catch is CancellationError {
                return
            }
            catch {
                // One failed IOReport sample must not stop sampling for the rest of the session (`WK-16`).
                Self.logger.error("Sampling failed, restarting: \(String(describing: error), privacy: .public)")
                try? await Task.sleep(for: Self.restartDelay)
            }
        }
    }

    private func updatePowerScales(with report: Report) async -> Void {
        for (processor, processorReport) in report.processors {
            let highest = max(self.highestPower[processor] ?? 0, processorReport.powerWatts?.peak ?? 0)
            self.highestPower[processor] = highest
            let calibration = await self.book.calibration(of: processor)
            self.calibrations[processor] = calibration
            self.powerScales[processor] = PowerScale.watts(calibratedPeak: calibration?.peakPowerWatts, highestSeen: highest)
        }
    }

    // The progress stream allows one consumer, so the model reads it and the views read `calibrationStatus`.
    private func followCalibration() async -> Void {
        for await progress in self.coordinator.progress {
            self.calibrationStatus.apply(progress)
        }
    }
}
