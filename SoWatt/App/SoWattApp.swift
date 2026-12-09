import SwiftUI

/// So, watt? runs without a window, Dock icon or menu bar item (`UI-1`). The settings scene opens only on request (`UI-13`).
@main
struct SoWattApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        return Settings {
            EmptyView()
        }
    }
}
