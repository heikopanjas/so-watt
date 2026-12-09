import SwiftUI

/// One series as a path: each segment is a separate subpath, so missing values leave gaps (`UI-9`).
struct GraphLine: Shape {
    let points: [ChartPoint]
    let timeRange: ClosedRange<Date>
    let maximum: Double

    func path(in rect: CGRect) -> Path {
        var path = Path()
        var segment: Int?
        for point in self.points {
            let position = GraphGeometry.position(date: point.date, value: point.value, timeRange: self.timeRange, maximum: self.maximum, in: rect)
            if segment == point.segment {
                path.addLine(to: position)
            }
            else {
                path.move(to: position)
                segment = point.segment
            }
        }

        return path
    }
}
