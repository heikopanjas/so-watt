import AppKit
import SwiftUI

/// The settings window (`UI-13`–`UI-15d`): a toolbar with one tab each for general settings and the hotkey, the panel's
/// rows, and calibration.
struct SettingsView: View {
    @Bindable var model: AppModel
    @Bindable var loginItem: LoginItem

    var body: some View {
        return TabView {
            Tab("General", systemImage: "gearshape") {
                GeneralSettingsView(model: self.model, loginItem: self.loginItem)
            }
            Tab("Rows", systemImage: "rectangle.grid.1x2") {
                RowSettingsView(model: self.model)
            }
            Tab("Peak Power", systemImage: "bolt") {
                PeakPowerSettingsView(model: self.model)
            }
        }
        .onDisappear {
            // Without a Dock icon there is nothing to return to; give focus back to the app the user came from.
            NSApp.deactivate()
        }
    }
}
