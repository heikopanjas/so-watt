import AppKit
import WattKit

/// Starts sampling and display tracking at launch; nothing is shown until the panel opens (`UI-1`, `UI-2`).
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel(environment: .live)
    let notchLocator = NotchLocator()

    func applicationDidFinishLaunching(_ notification: Notification) -> Void {
        self.model.start()
        self.notchLocator.start()
    }
}
