import CoreGraphics
import Testing

@testable import SoWatt

struct NotchGeometryTests {
    /// A 14" MacBook Pro in its default scaling: 1512 × 982 points, 32 pt notch, menu bar as tall as the notch.
    private static let builtIn = CGRect(x: 0, y: 0, width: 1512, height: 982)

    /// A 1440p display to the right of the built-in one, with a 25 pt menu bar.
    private static let external = CGRect(x: 1512, y: 0, width: 2560, height: 1440)

    @Test func realNotchLiesBetweenTheTopAreas() {
        let notch = NotchGeometry.notch(
            displayID: 1, frame: Self.builtIn, visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 950), safeAreaTop: 32, leftAreaWidth: 662, rightAreaWidth: 662,
            menuBarThickness: 24)

        #expect(notch == Notch(displayID: 1, screenFrame: Self.builtIn, rect: CGRect(x: 662, y: 950, width: 188, height: 32), isVirtual: false))
    }

    @Test func displayWithoutNotchGetsVirtualNotchAtTopCentre() {
        let notch = NotchGeometry.notch(
            displayID: 2, frame: Self.external, visibleFrame: CGRect(x: 1512, y: 0, width: 2560, height: 1415), safeAreaTop: 0, leftAreaWidth: nil, rightAreaWidth: nil,
            menuBarThickness: 24)

        #expect(notch == Notch(displayID: 2, screenFrame: Self.external, rect: CGRect(x: 2692, y: 1415, width: 200, height: 25), isVirtual: true))
    }

    @Test func hiddenMenuBarUsesTheMenuBarThickness() {
        let notch = NotchGeometry.notch(
            displayID: 2, frame: Self.external, visibleFrame: Self.external, safeAreaTop: 0, leftAreaWidth: nil, rightAreaWidth: nil, menuBarThickness: 24)

        #expect(notch.rect == CGRect(x: 2692, y: 1416, width: 200, height: 24))
        #expect(notch.isVirtual == true)
    }

    @Test(arguments: [(CGFloat?.some(662), CGFloat?.none), (nil, 662)])
    func safeAreaWithoutBothTopAreasIsVirtual(left: CGFloat?, right: CGFloat?) {
        let notch = NotchGeometry.notch(
            displayID: 1, frame: Self.builtIn, visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 950), safeAreaTop: 32, leftAreaWidth: left, rightAreaWidth: right,
            menuBarThickness: 24)

        #expect(notch.isVirtual == true)
        #expect(notch.rect == CGRect(x: 656, y: 950, width: 200, height: 32))
    }
}
