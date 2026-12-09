import SwiftUI
import WattKit

/// The Peak Power tab: each processor's calibrated peak and Calibrate Again (`UI-15a`).
struct PeakPowerSettingsView: View {
    let model: AppModel

    var body: some View {
        return Form {
            Section {
                ForEach(Processor.allCases, id: \.self) { processor in
                    LabeledContent(processor.label) {
                        HStack(spacing: 6) {
                            if self.model.calibrationStatus.measuring == processor {
                                ProgressView()
                                    .controlSize(.small)
                            }
                            Text(CalibrationDetail.text(for: processor, calibration: self.model.calibrations[processor], status: self.model.calibrationStatus))
                                .monospacedDigit()
                        }
                    }
                }

                Button("Calibrate Again") {
                    self.model.calibrateAll()
                }
                .disabled(self.model.calibrationStatus.isRunning)
            } header: {
                Text("Peak Power")
            } footer: {
                Text("Calibration loads the CPU, GPU and ANE one after another, about 10 seconds each. The fans may spin up.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}
