import CoreGraphics

/// Where the open panel sits: centred below the top edge of its display, on the notch (`UI-6`).
enum PanelGeometry {
    /// Size of the open panel, which the graphs fill (`UI-7`).
    static let expandedSize = CGSize(width: 560, height: 250)

    /// The panel window's frame for `notch`. The window keeps this frame while the panel grows inside it.
    static func frame(for notch: Notch) -> CGRect {
        let width = max(Self.expandedSize.width, notch.rect.width)
        return CGRect(x: notch.rect.midX - width / 2, y: notch.screenFrame.maxY - Self.expandedSize.height, width: width, height: Self.expandedSize.height)
    }

    /// Whether `point` is in `rect`, counting its top edge: at the very top of a display the pointer's `y` equals the
    /// display's `maxY`, which `CGRect.contains(_:)` leaves out.
    static func contains(_ rect: CGRect, _ point: CGPoint) -> Bool {
        guard point.x >= rect.minX else {
            return false
        }

        guard point.x < rect.maxX else {
            return false
        }

        return point.y >= rect.minY && point.y <= rect.maxY
    }
}
