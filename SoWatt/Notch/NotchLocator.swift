import AppKit
import Observation
import os

/// The notches of all connected displays, kept current when displays are added, removed, rearranged or change resolution.
@MainActor
@Observable
final class NotchLocator {
    private static let logger = Logger(subsystem: "com.panjas.SoWatt", category: "notch")

    private(set) var notches: [Notch] = []

    /// Called after the notches changed because displays changed.
    @ObservationIgnored var onChange: (@MainActor () -> Void)?

    @ObservationIgnored private var observer: (any NSObjectProtocol)?

    /// Finds the notches and starts following display changes. Call once, at launch.
    func start() -> Void {
        self.update()
        self.observer = NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.update()
                self?.onChange?()
            }
        }
    }

    private func update() -> Void {
        var notches: [Notch] = []
        for screen in NSScreen.screens {
            if let notch = NotchGeometry.notch(for: screen) {
                notches.append(notch)
                Self.logger.notice(
                    "Display \(notch.displayID, privacy: .public) (\(screen.localizedName, privacy: .public)): notch at \(String(describing: notch.rect), privacy: .public), virtual: \(notch.isVirtual, privacy: .public)"
                )
            }
        }

        self.notches = notches
    }
}
