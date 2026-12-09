import Testing

@testable import SoWatt

struct PanelMotionTests {
    @Test func settingAndReduceMotionChooseTheMotion() {
        #expect(PanelMotion(animates: true, reduceMotion: false) == .grow)
        #expect(PanelMotion(animates: true, reduceMotion: true) == .fade)
        #expect(PanelMotion(animates: false, reduceMotion: false) == PanelMotion.none)
        #expect(PanelMotion(animates: false, reduceMotion: true) == PanelMotion.none)
    }

    /// Switched off, nothing animates and the window goes at once.
    @Test func noMotionHasNoAnimationAndNoClosingTime() {
        #expect(PanelMotion.none.animation == nil)
        #expect(PanelMotion.none.closingTime == .zero)
        #expect(PanelMotion.grow.animation != nil)
        #expect(PanelMotion.fade.animation != nil)
        #expect(PanelMotion.grow.closingTime == .seconds(PanelMotion.duration))
        #expect(PanelMotion.fade.closingTime == .seconds(PanelMotion.duration))
    }
}
