import Observation
import ServiceManagement
import os

/// Launch at login (`UI-15c`), through `SMAppService` without a helper. `isEnabled` follows the toggle; ``refresh()`` reads
/// the real status, which the user can also change in System Settings › General › Login Items.
@MainActor
@Observable
final class LoginItem {
    private static let logger = Logger(subsystem: "com.panjas.SoWatt", category: "login-item")

    var isEnabled = false

    /// Registered, but the user has to approve it in System Settings.
    private(set) var needsApproval = false

    @ObservationIgnored private let service = SMAppService.mainApp

    init() {
        self.refresh()
    }

    func refresh() -> Void {
        let status = self.service.status
        self.needsApproval = status == .requiresApproval
        self.isEnabled = status == .enabled || self.needsApproval
    }

    /// Registers or unregisters to match ``isEnabled``. Does nothing when the status already matches, so a refresh does
    /// not register again.
    func apply() -> Void {
        let isRegistered = self.service.status == .enabled || self.service.status == .requiresApproval
        guard isRegistered != self.isEnabled else {
            return
        }

        do {
            if self.isEnabled == true {
                try self.service.register()
            }
            else {
                try self.service.unregister()
            }
        }
        catch {
            Self.logger.error("Could not change launch at login: \(error.localizedDescription, privacy: .public)")
        }

        self.refresh()
    }
}
