import CoreGraphics
import Testing

@testable import SoWatt

struct PanelGeometryTests {
    private static let notch = Notch(
        displayID: 1, screenFrame: CGRect(x: 0, y: 0, width: 1512, height: 982), rect: CGRect(x: 662, y: 950, width: 188, height: 32), isVirtual: false)

    @Test func panelHangsFromTheTopCentredOnTheNotch() {
        let frame = PanelGeometry.frame(for: Self.notch, size: CGSize(width: 560, height: 250))

        #expect(frame == CGRect(x: 476, y: 732, width: 560, height: 250))
        #expect(frame.midX == Self.notch.rect.midX)
        #expect(frame.maxY == Self.notch.screenFrame.maxY)
    }

    @Test func panelIsNeverNarrowerThanTheNotch() {
        let wide = Notch(displayID: 1, screenFrame: CGRect(x: 0, y: 0, width: 3000, height: 1000), rect: CGRect(x: 1100, y: 960, width: 800, height: 40), isVirtual: false)

        #expect(PanelGeometry.frame(for: wide, size: CGSize(width: 700, height: 300)).width == 800)
    }

    @Test(arguments: [
        (CGPoint(x: 700, y: 982), true),
        (CGPoint(x: 662, y: 950), true),
        (CGPoint(x: 849, y: 960), true),
        (CGPoint(x: 850, y: 960), false),
        (CGPoint(x: 661, y: 960), false),
        (CGPoint(x: 700, y: 949), false),
        (CGPoint(x: 700, y: 983), false)
    ])
    func containsCountsTheTopEdge(point: CGPoint, contained: Bool) {
        #expect(PanelGeometry.contains(Self.notch.rect, point) == contained)
    }
}
