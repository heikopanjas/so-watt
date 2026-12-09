import AppKit
import KeyboardShortcuts
import SwiftUI
import WattKit

/// The settings window (`UI-13`–`UI-15d`): the hotkey, the ANE row, calibration, launch at login and quitting.
struct SettingsView: View {
    private static let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    @Bindable var model: AppModel
    @Bindable var loginItem: LoginItem

    var body: some View {
        return Form {
            Section {
                KeyboardShortcuts.Recorder("Open and close the panel:", name: .togglePanel)
                Button("Reset to ⌃⌥⌘W") {
                    KeyboardShortcuts.reset(.togglePanel)
                }
                Toggle("Show the Neural Engine (ANE)", isOn: self.$model.showsANE)
            } header: {
                Text("Panel")
            } footer: {
                Text("While the ANE row is off, the ANE is not measured at all, which lowers So, watt?'s own CPU use.")
                    .foregroundStyle(.secondary)
            }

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

            Section {
                Toggle("Launch at login", isOn: self.$loginItem.isEnabled)
                if self.loginItem.needsApproval == true {
                    Text("Approve So, watt? in System Settings › General › Login Items.")
                        .foregroundStyle(.secondary)
                }
                Button("Quit So, watt?") {
                    NSApp.terminate(nil)
                }
            } header: {
                Text("General")
            } footer: {
                Text("So, watt? \(Self.appVersion) · WattKit \(wattKitVersion)")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
        .onChange(of: self.loginItem.isEnabled) {
            self.loginItem.apply()
        }
        .onAppear {
            self.loginItem.refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            self.loginItem.refresh()
        }
        .onDisappear {
            // Without a Dock icon there is nothing to return to; give focus back to the app the user came from.
            NSApp.deactivate()
        }
    }
}
