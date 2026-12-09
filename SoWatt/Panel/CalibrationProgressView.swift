import SwiftUI
import WattKit

/// Calibration in the panel (`UI-16`): which processor is under load, the results so far, and a hint that the fans may
/// spin up. After the run it shows the results; a failure points to Calibrate Again in Settings (`WK-14`).
struct CalibrationProgressView: View {
    let model: AppModel

    var body: some View {
        let status = self.model.calibrationStatus
        return VStack(alignment: .leading, spacing: 10) {
            Text(self.title(for: status))
                .font(.headline)
                .foregroundStyle(ChartPalette.primaryText)

            ForEach(Processor.allCases, id: \.self) { processor in
                HStack(spacing: 8) {
                    Text(processor.label)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ChartPalette.primaryText)
                        .frame(width: 48, alignment: .leading)
                    if status.measuring == processor {
                        ProgressView()
                            .controlSize(.small)
                    }
                    Text(CalibrationDetail.text(for: processor, calibration: self.model.calibrations[processor], status: status))
                        .font(.subheadline)
                        .foregroundStyle(ChartPalette.secondaryText)
                        .monospacedDigit()
                }
                .accessibilityElement(children: .combine)
            }

            Text(self.footer(for: status))
                .font(.caption)
                .foregroundStyle(ChartPalette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func title(for status: CalibrationStatus) -> LocalizedStringKey {
        if status.isRunning == true {
            return "Calibrating Peak Power"
        }

        return "Calibration Finished"
    }

    private func footer(for status: CalibrationStatus) -> LocalizedStringKey {
        if status.isRunning == true {
            return "CPU, GPU and ANE run at full load one after another, about 10 seconds each. The fans may spin up."
        }

        if status.outcomes.values.contains(.failed) == true {
            return "Try again with Calibrate Again in Settings."
        }

        return "The power graphs now use these peaks."
    }
}
