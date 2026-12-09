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

    private static let animatesPanelKey = "animatesPanel"

    private(set) var history = History()
    private(set) var calibrationStatus = CalibrationStatus()

    /// The top of each processor's power graph, in W (`UI-8`, `UI-17`).
    private(set) var powerScales: [Processor: Double] = [:]

    /// How many interface and disk rows the panel needs; changes only when an interface or disk comes or goes, so the
    /// panel can follow it without being notified every second (`UI-7b`).
    private(set) var rows = PanelRows.none

    /// The stored calibration of each processor, for the settings window (`UI-15a`). Refreshed with every report, so
    /// raised peaks and new calibrations show up within a second.
    private(set) var calibrations: [Processor: ProcessorCalibration] = [:]

    /// The rows switched off in Settings (`UI-15d`). A hidden processor is not sampled at all, so it costs nothing;
    /// showing or hiding one restarts sampling with the new set of processors.
    var visibility: RowVisibility {
        didSet {
            guard self.visibility != oldValue else {
                return
            }

            self.visibility.save(to: self.defaults)
            if self.visibility.shownProcessors != oldValue.shownProcessors {
                self.startSampling()
            }
        }
    }

    /// Whether the panel grows and shrinks, or appears and disappears at once (`UI-15e`). On by default.
    var animatesPanel: Bool {
        didSet {
            if self.animatesPanel != oldValue {
                self.defaults.set(self.animatesPanel, forKey: Self.animatesPanelKey)
            }
        }
    }

    /// The processor rows the panel shows, in display order.
    var shownProcessors: [Processor] {
        return self.visibility.shownProcessors
    }

    /// The interface and disk rows the panel shows.
    var shownRows: PanelRows {
        return self.visibility.shown(self.rows)
    }

    /// How many rows the panel shows, for its height.
    var shownRowCount: Int {
        let rows = self.shownRows
        var count = self.shownProcessors.count + rows.interfaces.count + rows.disks.count
        if self.visibility.showsMemory == true {
            count += 1
        }

        return count
    }

    private let environment: WattKitEnvironment
    private let defaults: UserDefaults
    private let coordinator: CalibrationCoordinator
    private let book: CalibrationBook
    private var highestPower: [Processor: Double] = [:]
    private var sampling: Task<Void, Never>?

    /// Set while sampling fails, so a lasting failure is logged once, with its recovery, rather than every second.
    private var isFailing = false

    init(environment: WattKitEnvironment, defaults: UserDefaults) {
        let book = CalibrationBook(environment: environment)
        self.environment = environment
        self.defaults = defaults
        self.coordinator = CalibrationCoordinator(environment: environment, book: book)
        self.book = book
        self.visibility = RowVisibility(defaults: defaults)
        self.animatesPanel = defaults.object(forKey: Self.animatesPanelKey) as? Bool ?? true
    }

    /// Starts sampling and follows calibration progress. Call once, at launch.
    func start() -> Void {
        self.startSampling()
        Task {
            await self.followCalibration()
        }
    }

    /// Samples the shown processors, replacing any sampling already running.
    private func startSampling() -> Void {
        self.sampling?.cancel()
        let engine = SamplingEngine(environment: self.environment, book: self.book, processors: self.shownProcessors)
        self.sampling = Task {
            await self.sample(engine)
        }
    }

    /// Whether a processor has no calibration entry on this chip yet, so first-launch calibration is due (`UI-16`).
    func needsCalibration() async -> Bool {
        return await self.book.uncalibrated.isEmpty == false
    }

    /// Calibrates the processors without an entry on this chip and returns when done (first launch, `UI-16`). Call it
    /// from a task that lives as long as the app, so closing the panel does not cancel it (`UI-16a`).
    func calibrateMissing() async -> Void {
        await self.coordinator.calibrateMissing()
    }

    /// Calibrates every processor again (Calibrate again, `UI-15a`).
    func calibrateAll() -> Void {
        Task {
            await self.coordinator.calibrateAll()
        }
    }

    private func sample(_ engine: SamplingEngine) async -> Void {
        while Task.isCancelled == false {
            do {
                for try await report in engine {
                    // Replaced while this report was taken: the new sampling owns the history now.
                    guard Task.isCancelled == false else {
                        return
                    }

                    if self.isFailing == true {
                        self.isFailing = false
                        Self.logger.notice("Sampling recovered")
                    }

                    // Scales first, so a new peak is never drawn above the old scale for a frame.
                    await self.updatePowerScales(with: report)
                    self.history.append(report)
                    let rows = PanelRows(report: report)
                    if rows != self.rows {
                        self.rows = rows
                    }
                }
            }
            catch is CancellationError {
                return
            }
            catch {
                // One failed IOReport sample must not stop sampling for the rest of the session (`WK-16`).
                if self.isFailing == false {
                    self.isFailing = true
                    Self.logger.error("Sampling failed, retrying every second: \(String(describing: error), privacy: .public)")
                }

                // An empty report shows the outage as a gap and "–" rather than the last values (`UI-9`).
                guard Task.isCancelled == false else {
                    return
                }

                self.history.append(Report(timestamp: .now, processors: [:], memory: nil, interfaces: [], disks: [], temperatures: [:]))
                try? await Task.sleep(for: Self.restartDelay)
            }
        }
    }

    private func updatePowerScales(with report: Report) async -> Void {
        // Every processor, sampled or not, so the settings window shows a processor's calibration while its row is off.
        for processor in Processor.allCases {
            let calibration = await self.book.calibration(of: processor)
            // Assigned only on change: every assignment notifies the views, even with an equal value.
            if self.calibrations[processor] != calibration {
                self.calibrations[processor] = calibration
            }
        }

        for (processor, processorReport) in report.processors {
            let highest = max(self.highestPower[processor] ?? 0, processorReport.powerWatts?.peak ?? 0)
            self.highestPower[processor] = highest
            let scale = PowerScale.watts(calibratedPeak: self.calibrations[processor]?.peakPowerWatts, highestSeen: highest)
            if self.powerScales[processor] != scale {
                self.powerScales[processor] = scale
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
