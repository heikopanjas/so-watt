import SwiftUI

/// So, watt? runs without a window, Dock icon or menu bar item (`UI-1`). The settings window opens only from the gear in
/// the panel (`UI-13`).
@main
struct SoWattApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        return Settings {
            SettingsView(model: self.appDelegate.model, loginItem: self.appDelegate.loginItem)
        }
    }
}
