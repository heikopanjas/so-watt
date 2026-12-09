import AppKit
import KeyboardShortcuts
import Observation
import SwiftUI

/// Connects the hotkey, the pointer, clicks and Esc to ``PanelTriggers`` and carries out what it decides: shows the
/// panel on a notch and hides it again. Nothing is drawn while the panel is closed (`UI-2`).
@MainActor
final class PanelController {
    private static let escapeKeyCode: UInt16 = 53

    private let model: AppModel
    private let notchLocator: NotchLocator
    private let presentation: PanelPresentation
    private let panel: NotchPanel
    private var triggers = PanelTriggers()
    private var timer: Task<Void, Never>?
    private var timerDeadline: ContinuousClock.Instant?
    private var monitors: [Any] = []

    /// Set while a change of the panel's rows is being watched; one watch at a time.
    private var isTrackingRows = false

    init(model: AppModel, notchLocator: NotchLocator) {
        let presentation = PanelPresentation()
        self.model = model
        self.notchLocator = notchLocator
        self.presentation = presentation
        let hostingView = NSHostingView(rootView: NotchPanelView(presentation: presentation, model: model))
        hostingView.sizingOptions = []
        self.panel = NotchPanel(contentView: hostingView)
    }

    /// Listens for the hotkey, pointer movement, clicks and Esc. Call once, at launch.
    func start() -> Void {
        KeyboardShortcuts.onKeyUp(for: .togglePanel) { [weak self] in
            self?.hotkeyPressed()
        }
        self.notchLocator.onChange = { [weak self] in
            if let self {
                self.perform(self.triggers.displaysChanged())
            }
        }

        // Global monitors see events sent to other apps, local monitors those sent to this app's windows. Neither needs
        // Accessibility permission for mouse events.
        let pointerEvents: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .rightMouseDragged]
        let clickEvents: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        self.addGlobalMonitor(for: pointerEvents) { controller, _ in
            controller.pointerMoved()
        }
        self.addGlobalMonitor(for: clickEvents) { controller, _ in
            controller.clicked()
        }
        self.addLocalMonitor(for: pointerEvents) { controller, _ in
            controller.pointerMoved()
            return false
        }
        self.addLocalMonitor(for: .keyDown) { controller, event in
            return controller.keyDown(event)
        }
        // A click in another window of this app, such as Settings, is outside the panel too (`UI-11`).
        self.addLocalMonitor(for: clickEvents) { controller, event in
            if event.window !== controller.panel {
                controller.clicked()
            }

            return false
        }
    }

    private func addGlobalMonitor(for mask: NSEvent.EventTypeMask, handler: @escaping @MainActor (PanelController, NSEvent) -> Void) -> Void {
        let monitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            MainActor.assumeIsolated {
                if let self {
                    handler(self, event)
                }
            }
        }
        if let monitor {
            self.monitors.append(monitor)
        }
    }

    /// `handler` returns whether it consumed the event, which then goes no further.
    private func addLocalMonitor(for mask: NSEvent.EventTypeMask, handler: @escaping @MainActor (PanelController, NSEvent) -> Bool) -> Void {
        let monitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            let consumed = MainActor.assumeIsolated {
                guard let self else {
                    return false
                }

                return handler(self, event)
            }
            if consumed == true {
                return nil
            }

            return event
        }
        if let monitor {
            self.monitors.append(monitor)
        }
    }

    /// Opens the panel on the main display, pinned and showing calibration progress, for first-launch calibration
    /// (`UI-16`, `UI-16a`).
    func showForCalibration() -> Void {
        guard let notch = self.notchLocator.notches.first else {
            return
        }

        self.presentation.showsCalibration = true
        self.perform(self.triggers.openPinned(on: notch))
    }

    /// Calibration is over: the panel closes by the usual rules again.
    func calibrationFinished() -> Void {
        self.triggers.isPinned = false
        self.scheduleTick()
    }

    private func pointerMoved() -> Void {
        let location = NSEvent.mouseLocation
        let notch = self.notchLocator.notches.first { PanelGeometry.contains($0.rect, location) }
        let isInsidePanel = self.panel.isVisible && PanelGeometry.contains(self.panel.frame, location)
        self.triggers.pointerMoved(over: notch, isInsidePanel: isInsidePanel, at: .now)
        self.scheduleTick()
    }

    /// A click outside the panel window: opens the panel when it hit a notch, closes it otherwise (`UI-4a`, `UI-11`).
    private func clicked() -> Void {
        let location = NSEvent.mouseLocation
        let notch = self.notchLocator.notches.first { PanelGeometry.contains($0.rect, location) }
        self.perform(self.triggers.clicked(on: notch))
    }

    private func hotkeyPressed() -> Void {
        let location = NSEvent.mouseLocation
        let notches = self.notchLocator.notches
        let notch = notches.first { PanelGeometry.contains($0.screenFrame, location) } ?? notches.first
        self.perform(self.triggers.hotkeyPressed(notchUnderPointer: notch))
    }

    /// Esc in the panel closes it and is consumed; every other key, and Esc in other windows such as Settings, goes on.
    private func keyDown(_ event: NSEvent) -> Bool {
        guard event.keyCode == Self.escapeKeyCode else {
            return false
        }

        guard event.window === self.panel else {
            return false
        }

        guard let action = self.triggers.escapePressed() else {
            return false
        }

        self.perform(action)
        return true
    }

    private func perform(_ action: PanelTriggers.Action?) -> Void {
        switch action {
            case .open(let notch):
                self.show(on: notch)
            case .close:
                self.hide()
            case nil:
                break
        }

        self.scheduleTick()
    }

    /// The panel's motion, from the setting and Reduce Motion (`UI-15e`).
    private var motion: PanelMotion {
        return PanelMotion(animates: self.model.animatesPanel, reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    }

    private func show(on notch: Notch) -> Void {
        self.presentation.isExpanded = false
        self.presentation.notchSize = notch.rect.size
        self.presentation.expandedSize = self.expandedSize(below: notch)
        self.panel.setFrame(PanelGeometry.frame(for: notch, size: self.presentation.expandedSize), display: true)
        self.trackRows()
        self.panel.orderFrontRegardless()
        self.panel.makeKey()
        // Nothing to grow: show the full panel in the first frame.
        guard self.motion != .none else {
            self.presentation.isExpanded = true
            return
        }

        // Expand on the next turn of the run loop, so the view first renders at notch size and then grows from it. A close in
        // between wins, so a hidden window never keeps its content alive.
        Task {
            if self.triggers.openNotch != nil {
                self.presentation.isExpanded = true
            }
        }
    }

    private func hide() -> Void {
        self.presentation.isExpanded = false
        self.presentation.showsCalibration = false
        guard self.motion != .none else {
            self.panel.orderOut(nil)
            return
        }

        Task {
            try? await Task.sleep(for: self.motion.closingTime)
            // Reopened while closing: keep the window.
            if self.triggers.openNotch == nil {
                self.panel.orderOut(nil)
            }
        }
    }

    /// The open panel's size for the rows it shows, or for calibration (`UI-7b`, `UI-16`).
    private func expandedSize(below notch: Notch) -> CGSize {
        let showsCalibration = self.presentation.showsCalibration == true || self.model.calibrationStatus.isRunning == true
        return PanelLayout.size(notchHeight: notch.rect.height, rows: self.model.shownRowCount, showsCalibration: showsCalibration)
    }

    /// Resizes the open panel when an interface or disk comes or goes, a row is switched in Settings, or calibration
    /// starts or ends (`UI-7b`, `UI-15d`). The model changes `rows` only then, so this does not run every second.
    private func trackRows() -> Void {
        guard self.isTrackingRows == false else {
            return
        }

        self.isTrackingRows = true
        withObservationTracking {
            _ = self.model.shownRowCount
            _ = self.model.calibrationStatus.isRunning
            _ = self.presentation.showsCalibration
        } onChange: {
            Task { @MainActor [weak self] in
                self?.rowsChanged()
            }
        }
    }

    private func rowsChanged() -> Void {
        self.isTrackingRows = false
        // Closed: the next opening sizes the panel and watches again.
        guard let notch = self.triggers.openNotch else {
            return
        }

        let size = self.expandedSize(below: notch)
        self.trackRows()
        // Calibration progress changes the status often without changing the size.
        guard size != self.presentation.expandedSize else {
            return
        }

        let isShrinking = size.height < self.presentation.expandedSize.height
        self.presentation.expandedSize = size
        guard isShrinking == true else {
            self.panel.setFrame(PanelGeometry.frame(for: notch, size: size), display: true)
            return
        }

        guard self.motion != .none else {
            self.panel.setFrame(PanelGeometry.frame(for: notch, size: size), display: true)
            return
        }

        // Shrinking: the shape animates up first, then the window follows, so the rounded lower corners are never cut off.
        Task {
            try? await Task.sleep(for: self.motion.closingTime)
            if self.triggers.openNotch == notch {
                if self.presentation.expandedSize == size {
                    self.panel.setFrame(PanelGeometry.frame(for: notch, size: size), display: true)
                }
            }
        }
    }

    // One timer at a time, for the trigger's next deadline. Pointer events arrive often, so the timer is only replaced
    // when the deadline changes.
    private func scheduleTick() -> Void {
        let deadline = self.triggers.deadline
        guard deadline != self.timerDeadline else {
            return
        }

        self.timer?.cancel()
        self.timerDeadline = deadline
        guard let deadline else {
            return
        }

        self.timer = Task { [weak self] in
            do {
                try await ContinuousClock().sleep(until: deadline)
            }
            catch {
                return
            }

            self?.tick()
        }
    }

    private func tick() -> Void {
        self.timerDeadline = nil
        self.perform(self.triggers.tick(at: .now))
    }
}
