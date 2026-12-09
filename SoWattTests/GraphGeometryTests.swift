import CoreGraphics
import Foundation
import SwiftUI
import Testing

@testable import SoWatt

struct GraphGeometryTests {
    private static let start = Date(timeIntervalSince1970: 0)
    private static let range = Self.start ... Self.start.addingTimeInterval(60)
    private static let rect = CGRect(x: 0, y: 0, width: 120, height: 44)

    private static func position(_ second: Double, _ value: Double, maximum: Double = 100) -> CGPoint {
        return GraphGeometry.position(date: Self.start.addingTimeInterval(second), value: value, timeRange: Self.range, maximum: maximum, in: Self.rect)
    }

    /// One value per second from the start.
    private static func values(_ values: [Double?]) -> [(date: Date, value: Double?)] {
        return values.enumerated().map { (Self.start.addingTimeInterval(TimeInterval($0.offset)), $0.element) }
    }

    @Test func timeRunsLeftToRightAndValuesBottomToTop() {
        #expect(Self.position(0, 0) == CGPoint(x: 0, y: 42))
        #expect(Self.position(60, 100) == CGPoint(x: 120, y: 2))
        #expect(Self.position(30, 50) == CGPoint(x: 60, y: 22))
    }

    @Test func valuesOutsideTheScaleStayAtTheEdge() {
        #expect(Self.position(30, 130).y == 2)
        #expect(Self.position(30, -5).y == 42)
        #expect(Self.position(30, 5, maximum: 0).y == 42)
    }

    @Test func emptyTimeRangeDrawsAtTheRightEdge() {
        let point = GraphGeometry.position(date: Self.start, value: 50, timeRange: Self.start ... Self.start, maximum: 100, in: Self.rect)

        #expect(point.x == 120)
    }

    @Test func eachSegmentIsItsOwnSubpath() {
        let points = ChartData.segmented(.total, Self.values([10, 20, nil, 30, 40]))
        // The description lists the path's elements: `m` starts a subpath, `l` draws a line.
        let elements = GraphLine(points: points, timeRange: Self.range, maximum: 100).path(in: Self.rect).description.split(separator: " ")

        #expect(elements.filter { $0 == "m" }.count == 2)
        #expect(elements.filter { $0 == "l" }.count == 2)
    }

    @Test func onlyLoneValuesGetDots() {
        let points = ChartData.segmented(.total, Self.values([10, nil, 30, nil]))
        let path = GraphDots(points: points, timeRange: Self.range, maximum: 100).path(in: Self.rect)

        #expect(path.isEmpty == false)
        #expect(GraphDots(points: [], timeRange: Self.range, maximum: 100).path(in: Self.rect).isEmpty)
    }
}
