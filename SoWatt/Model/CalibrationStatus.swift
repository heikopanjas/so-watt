import WattKit

/// What the panel and the settings window show about calibration (`UI-15a`, `UI-16`): whether a run is going on, which
/// processor is under load, and each processor's result in the current or last run.
struct CalibrationStatus: Equatable {
    enum Outcome: Equatable {
        case measured(ProcessorCalibration)
        case failed
    }

    private(set) var isRunning = false
    private(set) var measuring: Processor?
    private(set) var outcomes: [Processor: Outcome] = [:]

    mutating func apply(_ progress: CalibrationProgress) -> Void {
        switch progress {
            case .measuring(let processor):
                if self.isRunning == false {
                    self.outcomes = [:]
                }

                self.isRunning = true
                self.measuring = processor
            case .measured(let processor, let calibration):
                self.outcomes[processor] = .measured(calibration)
            case .failed(let processor):
                self.outcomes[processor] = .failed
            case .finished:
                self.isRunning = false
                self.measuring = nil
        }
    }
}
