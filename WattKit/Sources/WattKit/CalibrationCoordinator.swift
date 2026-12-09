import Foundation

/// Runs calibrations (`WK-3`): automatically for processors without an entry (`UI-16`) and on request for all of them
/// (Calibrate again, `UI-15a`). Only one run happens at a time; sampling continues meanwhile.
public actor CalibrationCoordinator {
    /// The steps of every run, in order. Meant for a single consumer, the app.
    public nonisolated let progress: AsyncStream<CalibrationProgress>

    private let continuation: AsyncStream<CalibrationProgress>.Continuation
    private let environment: WattKitEnvironment
    private let book: CalibrationBook
    private var isRunning = false

    public init(environment: WattKitEnvironment, book: CalibrationBook) {
        (self.progress, self.continuation) = AsyncStream.makeStream(of: CalibrationProgress.self)
        self.environment = environment
        self.book = book
    }

    // Ends the consumer's `for await` loop instead of leaving it waiting forever.
    deinit {
        self.continuation.finish()
    }

    /// Calibrates each processor without an entry on this chip, in display order. A failure is stored as an entry without a
    /// peak, so it is not retried automatically (`WK-14`). Does nothing when every processor has an entry or a run is going on.
    /// Cancelling the calling task ends the run (after the current load, which cannot be interrupted) without storing anything
    /// for the processors not yet measured. Call it from a task that outlives the UI that shows the progress (`UI-16a`).
    public func calibrateMissing() async -> Void {
        await self.run(processors: await self.book.uncalibrated, keepsEarlierEntryOnFailure: false)
    }

    /// Calibrates every processor again. Success replaces an entry, failure keeps it (`UI-15a`). Does nothing while a run
    /// is going on.
    public func calibrateAll() async -> Void {
        await self.run(processors: Processor.allCases, keepsEarlierEntryOnFailure: true)
    }

    private func run(processors: [Processor], keepsEarlierEntryOnFailure: Bool) async -> Void {
        // Checked and set before the first suspension, so a call arriving during a run sees it.
        guard self.isRunning == false else {
            return
        }

        guard processors.isEmpty == false else {
            return
        }

        self.isRunning = true
        for processor in processors {
            self.continuation.yield(.measuring(processor))
            do {
                let calibration = try await self.environment.calibrator(for: processor).measure(at: Date())
                await self.book.record(calibration, of: processor)
                self.continuation.yield(.measured(processor, calibration))
            }
            catch is CancellationError {
                // Cancelled, not failed: record nothing, so the remaining processors are still calibrated automatically
                // next time instead of being stored as failed (`WK-14`).
                break
            }
            catch {
                if keepsEarlierEntryOnFailure == false {
                    await self.book.record(.unavailable(at: Date()), of: processor)
                }

                self.continuation.yield(.failed(processor))
            }
        }

        self.isRunning = false
        self.continuation.yield(.finished)
    }
}
