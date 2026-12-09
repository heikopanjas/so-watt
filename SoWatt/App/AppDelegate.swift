import AppKit
import WattKit

/// Starts sampling, display tracking and the panel's triggers at launch; nothing is shown until the panel opens
/// (`UI-1`, `UI-2`).
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel(environment: .live)
    let notchLocator = NotchLocator()
    let loginItem = LoginItem()
    private lazy var panelController = PanelController(model: self.model, notchLocator: self.notchLocator)

    func applicationDidFinishLaunching(_ notification: Notification) -> Void {
        self.model.start()
        self.notchLocator.start()
        self.panelController.start()
    }
}
