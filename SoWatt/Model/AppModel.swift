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

    private let engine: SamplingEngine
    private let coordinator: CalibrationCoordinator

    init(environment: WattKitEnvironment) {
        let book = CalibrationBook(environment: environment)
        self.engine = SamplingEngine(environment: environment, book: book)
        self.coordinator = CalibrationCoordinator(environment: environment, book: book)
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

    // The progress stream allows one consumer, so the model reads it and the views read `calibrationStatus`.
    private func followCalibration() async -> Void {
        for await progress in self.coordinator.progress {
            self.calibrationStatus.apply(progress)
        }
    }
}
