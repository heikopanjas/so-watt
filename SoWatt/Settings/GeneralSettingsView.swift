import AppKit
import KeyboardShortcuts
import SwiftUI
import WattKit

/// The General tab: launch at login, quitting, the versions, the panel's hotkey and its animation (`UI-3`, `UI-15b`,
/// `UI-15c`, `UI-15e`).
struct GeneralSettingsView: View {
    private static let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    @Bindable var model: AppModel
    @Bindable var loginItem: LoginItem

    var body: some View {
        return Form {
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
            }

            Section {
                // Not the last row: a grouped form lays out a footer that follows a toggle beside that toggle.
                Toggle("Animate opening and closing", isOn: self.$model.animatesPanel)
                KeyboardShortcuts.Recorder("Open and close the panel:", name: .togglePanel)
                Button("Reset to ⌃⌥⌘W") {
                    KeyboardShortcuts.reset(.togglePanel)
                }
            } header: {
                Text("Panel")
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
    }
}
