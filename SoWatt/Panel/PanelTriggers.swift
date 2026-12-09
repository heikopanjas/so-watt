/// When the panel opens and closes (`UI-3`–`UI-5`, `UI-11`, `UI-16a`). Fed with pointer, key and click events, and with
/// ``tick(at:)`` at ``deadline``. It knows no windows or clocks, so every rule is tested with plain values.
struct PanelTriggers {
    typealias Instant = ContinuousClock.Instant

    enum Action: Equatable {
        case open(Notch)
        case close
    }

    /// Resting in the notch this long opens the panel; passing through does not (`UI-4`, `UI-5`).
    static let hoverDelay: Duration = .seconds(1)

    /// Leaving the panel closes it after this long, so a pointer crossing the edge does not close it (`UI-11`).
    static let leaveGrace: Duration = .milliseconds(300)

    private enum State: Equatable {
        /// Not armed right after closing, until the pointer is outside every notch, so a pointer resting in the notch does
        /// not reopen the panel it just closed.
        case closed(isArmed: Bool)
        case hovering(Notch, since: Instant)

        /// The pointer-leave rule applies once the pointer has been inside, so a panel opened with the hotkey stays open
        /// while the pointer is elsewhere.
        case open(Notch, pointerEntered: Bool, leftAt: Instant?)
    }

    /// Set while first-launch calibration runs: leaving the panel and clicking outside do not close it (`UI-16a`).
    var isPinned = false

    private var state = State.closed(isArmed: true)

    /// The notch the open panel grows from; `nil` while closed.
    var openNotch: Notch? {
        if case .open(let notch, _, _) = self.state {
            return notch
        }

        return nil
    }

    /// When ``tick(at:)`` must be called next; `nil` when nothing is pending.
    var deadline: Instant? {
        switch self.state {
            case .closed:
                return nil
            case .hovering(_, let since):
                return since.advanced(by: Self.hoverDelay)
            case .open(_, _, let leftAt):
                return leftAt?.advanced(by: Self.leaveGrace)
        }
    }

    /// The pointer moved; `notch` is the notch under it, `isInsidePanel` whether it is inside the open panel.
    mutating func pointerMoved(over notch: Notch?, isInsidePanel: Bool, at now: Instant) -> Void {
        switch self.state {
            case .closed(let isArmed):
                guard let notch else {
                    self.state = .closed(isArmed: true)
                    return
                }

                if isArmed == true {
                    self.state = .hovering(notch, since: now)
                }
            case .hovering(let hovered, _):
                guard let notch else {
                    self.state = .closed(isArmed: true)
                    return
                }

                if notch != hovered {
                    self.state = .hovering(notch, since: now)
                }
            case .open(let open, let pointerEntered, let leftAt):
                if isInsidePanel == true {
                    self.state = .open(open, pointerEntered: true, leftAt: nil)
                    return
                }

                // A pinned panel ignores leaving, so no timer is started for it (`UI-16a`).
                guard self.isPinned == false else {
                    return
                }

                if pointerEntered == true {
                    if leftAt == nil {
                        self.state = .open(open, pointerEntered: true, leftAt: now)
                    }
                }
        }
    }

    /// The hotkey toggles the panel (`UI-11`). It opens on the display under the pointer, `notch` (`UI-3a`).
    mutating func hotkeyPressed(notchUnderPointer notch: Notch?) -> Action? {
        if case .open = self.state {
            return self.close()
        }

        guard let notch else {
            return nil
        }

        self.state = .open(notch, pointerEntered: false, leftAt: nil)
        return .open(notch)
    }

    /// Opens the panel on `notch` without user input and pins it, for first-launch calibration (`UI-16`, `UI-16a`).
    /// Returns `nil` when it is open already; it is pinned either way.
    mutating func openPinned(on notch: Notch) -> Action? {
        self.isPinned = true
        if case .open = self.state {
            return nil
        }

        self.state = .open(notch, pointerEntered: false, leftAt: nil)
        return .open(notch)
    }

    /// Displays were added, removed, rearranged or changed resolution: the open panel and a pending hover refer to old
    /// geometry, so the panel closes and hovering starts over.
    mutating func displaysChanged() -> Action? {
        switch self.state {
            case .open:
                return self.close()
            case .hovering:
                self.state = .closed(isArmed: true)
                return nil
            case .closed:
                return nil
        }
    }

    /// Esc closes the panel, also while it is pinned (`UI-11`, `UI-16a`).
    mutating func escapePressed() -> Action? {
        guard case .open = self.state else {
            return nil
        }

        return self.close()
    }

    /// A click anywhere but in the open panel; `notch` is the notch under the pointer. A click in a notch opens the panel
    /// there at once, also right after it closed (`UI-4a`); a click outside the open panel closes it, unless it is
    /// pinned (`UI-11`, `UI-16a`).
    mutating func clicked(on notch: Notch?) -> Action? {
        guard case .open = self.state else {
            guard let notch else {
                return nil
            }

            // The pointer is in the notch, which is part of the panel.
            self.state = .open(notch, pointerEntered: true, leftAt: nil)
            return .open(notch)
        }

        guard self.isPinned == false else {
            return nil
        }

        return self.close()
    }

    /// Time passed: opens after resting in the notch, closes after leaving the panel.
    mutating func tick(at now: Instant) -> Action? {
        guard let deadline = self.deadline else {
            return nil
        }

        guard now >= deadline else {
            return nil
        }

        switch self.state {
            case .hovering(let notch, _):
                // The pointer is in the notch, which is part of the panel.
                self.state = .open(notch, pointerEntered: true, leftAt: nil)
                return .open(notch)
            case .open(let notch, let pointerEntered, _):
                guard self.isPinned == false else {
                    // Pinned after the pointer left: forget the leave, or the passed deadline would fire again at once.
                    self.state = .open(notch, pointerEntered: pointerEntered, leftAt: nil)
                    return nil
                }

                return self.close()
            case .closed:
                return nil
        }
    }

    private mutating func close() -> Action {
        self.state = .closed(isArmed: false)
        return .close
    }
}
