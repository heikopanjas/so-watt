import CoreGraphics

/// Where the open panel sits: centred below the top edge of its display, on the notch (`UI-6`).
enum PanelGeometry {
    /// The panel window's frame for `notch` and the panel's `size` (`PanelLayout`). The window keeps this frame while the
    /// panel grows inside it.
    static func frame(for notch: Notch, size: CGSize) -> CGRect {
        let width = max(size.width, notch.rect.width)
        return CGRect(x: notch.rect.midX - width / 2, y: notch.screenFrame.maxY - size.height, width: width, height: size.height)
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
