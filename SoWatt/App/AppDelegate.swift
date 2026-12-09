import AppKit
import WattKit

/// Starts sampling, display tracking and the panel's triggers at launch; nothing is shown until the panel opens
/// (`UI-1`, `UI-2`).
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel(environment: .live, defaults: .standard)
    let notchLocator = NotchLocator()
    let loginItem = LoginItem()
    private lazy var panelController = PanelController(model: self.model, notchLocator: self.notchLocator)

    /// Set when the app runs as the host of `SoWattTests`; then it must not load CPU, GPU and ANE for calibration.
    private static var isHostingTests: Bool {
        return ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    func applicationDidFinishLaunching(_ notification: Notification) -> Void {
        self.model.start()
        self.notchLocator.start()
        self.panelController.start()
        guard Self.isHostingTests == false else {
            return
        }

        // Owned by the app delegate, which lives as long as the app, so closing the panel does not stop calibration.
        Task {
            await self.calibrateIfNeeded()
        }
    }

    /// First launch on this chip: open the panel, pinned, and calibrate the processors without an entry (`UI-16`,
    /// `UI-16a`).
    private func calibrateIfNeeded() async -> Void {
        guard await self.model.needsCalibration() == true else {
            return
        }

        self.panelController.showForCalibration()
        await self.model.calibrateMissing()
        self.panelController.calibrationFinished()
    }
}
