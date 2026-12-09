import SwiftUI

/// Dots for the values that stand alone between gaps, which a line cannot show (`UI-9`).
struct GraphDots: Shape {
    static let diameter: CGFloat = 3.5

    let points: [ChartPoint]
    let timeRange: ClosedRange<Date>
    let maximum: Double

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for point in self.points where point.isIsolated == true {
            let center = GraphGeometry.position(date: point.date, value: point.value, timeRange: self.timeRange, maximum: self.maximum, in: rect)
            path.addEllipse(in: CGRect(x: center.x - Self.diameter / 2, y: center.y - Self.diameter / 2, width: Self.diameter, height: Self.diameter))
        }

        return path
    }
}
