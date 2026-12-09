import SwiftUI
import WattKit

/// The open panel's content: CPU, GPU and ANE, each with a load and a power graph over the last 60 seconds (`UI-7`).
/// While a calibration runs, and after first-launch calibration until the panel closes, it shows calibration instead
/// (`UI-16`). `topInset` keeps it below the notch.
struct PanelContentView: View {
    private static let shownSeconds: TimeInterval = 60

    let model: AppModel
    let topInset: CGFloat
    let showsCalibration: Bool

    @Environment(\.openSettings) private var openSettings

    var body: some View {
        return self.content
            .padding(.horizontal, 20)
            .padding(.top, self.topInset + 8)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .overlay(alignment: .topTrailing) {
                // Beside the notch, in the strip the content leaves free.
                Button("Settings", systemImage: "gearshape") {
                    // The app has no Dock icon, so it is not active; activate it so the window comes to the front.
                    NSApp.activate()
                    self.openSettings()
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .foregroundStyle(ChartPalette.secondaryText)
                .frame(height: self.topInset)
                .padding(.trailing, 20)
                .help("Settings")
            }
            // The panel is always black, so system controls such as the progress indicator use their dark look.
            .environment(\.colorScheme, .dark)
    }

    @ViewBuilder private var content: some View {
        if self.showsCalibration == true || self.model.calibrationStatus.isRunning == true {
            CalibrationProgressView(model: self.model)
        }
        else {
            self.graphs
        }
    }

    private var graphs: some View {
        let reports = self.model.history.reports
        let end = reports.last?.timestamp ?? .now
        let timeRange = end.addingTimeInterval(-Self.shownSeconds) ... end
        return VStack(spacing: 10) {
            ForEach(Processor.allCases, id: \.self) { processor in
                ProcessorRow(
                    processor: processor,
                    reports: reports,
                    timeRange: timeRange,
                    powerScale: self.model.powerScales[processor] ?? PowerScale.minimumWatts,
                    isCalibrated: self.model.calibrations[processor]?.peakPowerWatts != nil
                )
            }
        }
    }
}
