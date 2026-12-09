import SwiftUI
import WattKit

/// The open panel's content (`UI-7`, `UI-7b`): CPU and GPU with load, power and temperature, the ANE with load and power,
/// memory, one row per active interface and one per disk, all over the last 60 seconds, each unless it is switched off in
/// Settings (`UI-15d`). While a calibration runs, and after first-launch calibration until the panel closes, it shows
/// calibration instead (`UI-16`). `topInset` keeps it below the notch.
struct PanelContentView: View {
    private static let shownSeconds: TimeInterval = 60

    let model: AppModel
    let topInset: CGFloat
    let showsCalibration: Bool

    @Environment(\.openSettings) private var openSettings

    var body: some View {
        return self.content
            .padding(.horizontal, PanelLayout.horizontalPadding)
            .padding(.top, self.topInset + PanelLayout.topPadding)
            .padding(.bottom, PanelLayout.bottomPadding)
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
                .padding(.trailing, PanelLayout.horizontalPadding)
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
        return VStack(spacing: PanelLayout.rowSpacing) {
            ForEach(self.model.shownProcessors, id: \.self) { processor in
                ProcessorRow(
                    processor: processor,
                    reports: reports,
                    timeRange: timeRange,
                    powerScale: self.model.powerScales[processor] ?? PowerScale.minimumWatts,
                    isCalibrated: self.model.calibrations[processor]?.peakPowerWatts != nil
                )
                .frame(height: PanelLayout.rowHeight)
            }

            if self.model.visibility.showsMemory == true {
                MemoryRow(reports: reports, timeRange: timeRange)
                    .frame(height: PanelLayout.rowHeight)
            }

            ForEach(self.model.shownRows.interfaces) { interface in
                InterfaceRow(id: interface.id, name: interface.name, reports: reports, timeRange: timeRange)
                    .frame(height: PanelLayout.rowHeight)
            }

            ForEach(self.model.shownRows.disks) { disk in
                DiskRow(id: disk.id, name: disk.name, reports: reports, timeRange: timeRange)
                    .frame(height: PanelLayout.rowHeight)
            }

            if self.model.shownRowCount == 0 {
                Text("Every row is switched off. Choose rows in Settings.")
                    .font(.subheadline)
                    .foregroundStyle(ChartPalette.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: PanelLayout.rowHeight)
            }
        }
    }
}
