import Foundation
import WattKit

/// What the settings window says about one processor's calibration (`UI-15a`): its progress during a run, otherwise the
/// stored peak.
enum CalibrationDetail {
    static func text(for processor: Processor, calibration: ProcessorCalibration?, status: CalibrationStatus) -> String {
        if status.measuring == processor {
            return String(localized: "Measuring…")
        }

        if calibration == nil {
            if status.isRunning == true {
                if status.outcomes[processor] == nil {
                    return String(localized: "Waiting")
                }
            }
        }

        let peak = calibration?.peakPowerWatts
        if status.outcomes[processor] == .failed {
            guard let peak else {
                return String(localized: "Failed")
            }

            return String(localized: "Failed, keeps \(ValueFormat.power(peak))")
        }

        if let peak {
            return ValueFormat.power(peak)
        }

        if calibration != nil {
            return String(localized: "Could not be measured")
        }

        return String(localized: "Not calibrated")
    }
}
