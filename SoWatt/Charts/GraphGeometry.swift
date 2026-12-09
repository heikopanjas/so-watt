import CoreGraphics
import Foundation

/// Where a value sits in a graph: time from left to right over `timeRange`, value from bottom to top from 0 to `maximum`.
enum GraphGeometry {
    /// Keeps a 2 pt line at 0 or at the maximum from losing half its stroke to the graph's edge.
    static let verticalInset: CGFloat = 2

    /// The position of `value` at `date` in `rect`. Values outside 0 … `maximum` are drawn at the nearest edge.
    static func position(date: Date, value: Double, timeRange: ClosedRange<Date>, maximum: Double, in rect: CGRect) -> CGPoint {
        let span = timeRange.upperBound.timeIntervalSince(timeRange.lowerBound)
        var x = rect.maxX
        if span > 0 {
            x = rect.minX + CGFloat(date.timeIntervalSince(timeRange.lowerBound) / span) * rect.width
        }

        var fraction = 0.0
        if maximum > 0 {
            fraction = min(max(value / maximum, 0), 1)
        }

        let height = rect.height - 2 * Self.verticalInset
        return CGPoint(x: x, y: rect.maxY - Self.verticalInset - CGFloat(fraction) * height)
    }
}
