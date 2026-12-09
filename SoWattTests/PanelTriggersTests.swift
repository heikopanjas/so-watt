import CoreGraphics
import Testing

@testable import SoWatt

struct PanelTriggersTests {
    private static let start = ContinuousClock.now
    private static let builtIn = Notch(
        displayID: 1, screenFrame: CGRect(x: 0, y: 0, width: 1512, height: 982), rect: CGRect(x: 662, y: 950, width: 188, height: 32), isVirtual: false)
    private static let external = Notch(
        displayID: 2, screenFrame: CGRect(x: 1512, y: 0, width: 2560, height: 1440), rect: CGRect(x: 2692, y: 1415, width: 200, height: 25), isVirtual: true)

    private static func at(_ milliseconds: Int) -> ContinuousClock.Instant {
        return Self.start.advanced(by: .milliseconds(milliseconds))
    }

    /// Triggers with the panel opened by resting in the built-in notch, and the pointer still there.
    private static func openedByHover() -> PanelTriggers {
        var triggers = PanelTriggers()
        triggers.pointerMoved(over: Self.builtIn, isInsidePanel: false, at: Self.at(0))
        _ = triggers.tick(at: Self.at(1000))
        return triggers
    }

    // MARK: Opening

    @Test func restingInTheNotchForASecondOpens() {
        var triggers = PanelTriggers()
        triggers.pointerMoved(over: Self.builtIn, isInsidePanel: false, at: Self.at(0))
        triggers.pointerMoved(over: Self.builtIn, isInsidePanel: false, at: Self.at(400))

        #expect(triggers.deadline == Self.at(1000))
        #expect(triggers.tick(at: Self.at(999)) == nil)
        #expect(triggers.tick(at: Self.at(1000)) == .open(Self.builtIn))
        #expect(triggers.openNotch == Self.builtIn)
    }

    @Test func passingThroughTheNotchDoesNotOpen() {
        var triggers = PanelTriggers()
        triggers.pointerMoved(over: Self.builtIn, isInsidePanel: false, at: Self.at(0))
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(300))

        #expect(triggers.deadline == nil)
        #expect(triggers.tick(at: Self.at(1000)) == nil)
        #expect(triggers.openNotch == nil)
    }

    @Test func movingToAnotherNotchRestartsTheDelay() {
        var triggers = PanelTriggers()
        triggers.pointerMoved(over: Self.builtIn, isInsidePanel: false, at: Self.at(0))
        triggers.pointerMoved(over: Self.external, isInsidePanel: false, at: Self.at(800))

        #expect(triggers.tick(at: Self.at(1000)) == nil)
        #expect(triggers.tick(at: Self.at(1800)) == .open(Self.external))
    }

    @Test func hotkeyOpensOnTheDisplayUnderThePointer() {
        var triggers = PanelTriggers()

        #expect(triggers.hotkeyPressed(notchUnderPointer: Self.external) == .open(Self.external))
        #expect(triggers.openNotch == Self.external)
    }

    @Test func hotkeyWhileHoveringOpensAtOnce() {
        var triggers = PanelTriggers()
        triggers.pointerMoved(over: Self.builtIn, isInsidePanel: false, at: Self.at(0))

        #expect(triggers.hotkeyPressed(notchUnderPointer: Self.builtIn) == .open(Self.builtIn))
    }

    /// A click in the notch opens at once, without the hover delay (`UI-4a`).
    @Test func clickInTheNotchOpensAtOnce() {
        var triggers = PanelTriggers()
        triggers.pointerMoved(over: Self.external, isInsidePanel: false, at: Self.at(0))

        #expect(triggers.clicked(on: Self.external) == .open(Self.external))
        #expect(triggers.openNotch == Self.external)
        // The pointer is in the panel already: leaving it closes it.
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(100))
        #expect(triggers.tick(at: Self.at(400)) == .close)
    }

    /// Closed with Esc while the pointer rests in the notch: hovering does not reopen it, a click does.
    @Test func clickReopensRightAfterClosing() {
        var triggers = Self.openedByHover()
        _ = triggers.escapePressed()

        #expect(triggers.clicked(on: Self.builtIn) == .open(Self.builtIn))
    }

    @Test func hotkeyWithoutAnyDisplayDoesNothing() {
        var triggers = PanelTriggers()

        #expect(triggers.hotkeyPressed(notchUnderPointer: nil) == nil)
    }

    // MARK: Closing

    @Test func leavingThePanelClosesAfterTheGracePeriod() {
        var triggers = Self.openedByHover()
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(2000))
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(2100))

        #expect(triggers.deadline == Self.at(2300))
        #expect(triggers.tick(at: Self.at(2299)) == nil)
        #expect(triggers.tick(at: Self.at(2300)) == .close)
        #expect(triggers.openNotch == nil)
    }

    @Test func returningWithinTheGracePeriodKeepsItOpen() {
        var triggers = Self.openedByHover()
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(2000))
        triggers.pointerMoved(over: nil, isInsidePanel: true, at: Self.at(2200))

        #expect(triggers.deadline == nil)
        #expect(triggers.tick(at: Self.at(2300)) == nil)
    }

    @Test func hotkeyPanelStaysOpenUntilThePointerHasBeenInside() {
        var triggers = PanelTriggers()
        _ = triggers.hotkeyPressed(notchUnderPointer: Self.builtIn)
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(0))

        #expect(triggers.deadline == nil)

        triggers.pointerMoved(over: nil, isInsidePanel: true, at: Self.at(100))
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(200))

        #expect(triggers.tick(at: Self.at(500)) == .close)
    }

    @Test func escapeClickOutsideAndHotkeyClose() {
        var escaped = Self.openedByHover()
        var clicked = Self.openedByHover()
        var toggled = Self.openedByHover()

        #expect(escaped.escapePressed() == .close)
        #expect(clicked.clicked(on: nil) == .close)
        #expect(toggled.hotkeyPressed(notchUnderPointer: Self.builtIn) == .close)
    }

    @Test func escapeAndClicksDoNothingWhileClosed() {
        var triggers = PanelTriggers()

        #expect(triggers.escapePressed() == nil)
        #expect(triggers.clicked(on: nil) == nil)
        #expect(triggers.tick(at: Self.at(5000)) == nil)
    }

    @Test func doesNotReopenUntilThePointerLeftTheNotch() {
        var triggers = Self.openedByHover()
        _ = triggers.escapePressed()
        triggers.pointerMoved(over: Self.builtIn, isInsidePanel: false, at: Self.at(2000))

        #expect(triggers.deadline == nil)

        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(2100))
        triggers.pointerMoved(over: Self.builtIn, isInsidePanel: false, at: Self.at(2200))

        #expect(triggers.tick(at: Self.at(3200)) == .open(Self.builtIn))
    }

    // MARK: Pinned during first-launch calibration

    @Test func pinnedPanelIgnoresLeavingAndClicksOutside() {
        var triggers = Self.openedByHover()
        triggers.isPinned = true
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(2000))

        #expect(triggers.tick(at: Self.at(5000)) == nil)
        #expect(triggers.clicked(on: nil) == nil)
        #expect(triggers.clicked(on: Self.external) == nil)
        #expect(triggers.openNotch == Self.builtIn)
    }

    @Test func pinnedPanelStillClosesWithEscapeAndHotkey() {
        var escaped = Self.openedByHover()
        var toggled = Self.openedByHover()
        escaped.isPinned = true
        toggled.isPinned = true

        #expect(escaped.escapePressed() == .close)
        #expect(toggled.hotkeyPressed(notchUnderPointer: nil) == .close)
    }

    @Test func openPinnedOpensWithoutInputAndPins() {
        var triggers = PanelTriggers()

        #expect(triggers.openPinned(on: Self.builtIn) == .open(Self.builtIn))
        #expect(triggers.isPinned == true)

        triggers.pointerMoved(over: nil, isInsidePanel: true, at: Self.at(0))
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(100))
        #expect(triggers.tick(at: Self.at(1000)) == nil)
        #expect(triggers.clicked(on: nil) == nil)
    }

    @Test func openPinnedWhileOpenOnlyPins() {
        var triggers = Self.openedByHover()

        #expect(triggers.openPinned(on: Self.external) == nil)
        #expect(triggers.isPinned == true)
        #expect(triggers.openNotch == Self.builtIn)
    }

    @Test func unpinnedPanelClosesNormallyAgain() {
        var triggers = PanelTriggers()
        _ = triggers.openPinned(on: Self.builtIn)
        triggers.isPinned = false

        #expect(triggers.clicked(on: nil) == .close)
    }

    @Test func pinnedPanelStartsNoLeaveTimer() {
        var triggers = PanelTriggers()
        _ = triggers.openPinned(on: Self.builtIn)
        triggers.pointerMoved(over: nil, isInsidePanel: true, at: Self.at(0))
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(100))

        #expect(triggers.deadline == nil)
    }

    @Test func tickWhilePinnedClearsAPassedDeadline() {
        var triggers = Self.openedByHover()
        triggers.pointerMoved(over: nil, isInsidePanel: false, at: Self.at(2000))
        _ = triggers.openPinned(on: Self.builtIn)

        #expect(triggers.tick(at: Self.at(2300)) == nil)
        // A deadline left in the past would make the controller tick again at once, over and over.
        #expect(triggers.deadline == nil)
        #expect(triggers.openNotch == Self.builtIn)
    }

    @Test func displayChangeClosesThePanelAndResetsHovering() {
        var open = Self.openedByHover()
        var hovering = PanelTriggers()
        var closed = PanelTriggers()
        hovering.pointerMoved(over: Self.builtIn, isInsidePanel: false, at: Self.at(0))

        #expect(open.displaysChanged() == .close)
        #expect(hovering.displaysChanged() == nil)
        #expect(hovering.deadline == nil)
        #expect(closed.displaysChanged() == nil)
    }
}
