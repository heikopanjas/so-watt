import CoreGraphics

/// The panel's size (`UI-7b`): rows of up to three graphs, 900 pt wide, as tall as its rows below the notch.
enum PanelLayout {
    static let width: CGFloat = 900
    /// Tall enough for the CPU label with its three-line legend, and a two-line disk name with its legend.
    static let rowHeight: CGFloat = 62
    static let rowSpacing: CGFloat = 6
    static let labelWidth: CGFloat = 110
    static let horizontalPadding: CGFloat = 20

    /// Space between the notch and the first row, and below the last row.
    static let topPadding: CGFloat = 8
    static let bottomPadding: CGFloat = 16

    /// The open panel's size for `processors` processor rows, the memory row and `rows` below a notch `notchHeight` tall.
    static func size(notchHeight: CGFloat, processors: Int, rows: PanelRows) -> CGSize {
        let count = CGFloat(processors + 1 + rows.interfaces.count + rows.disks.count)
        let height = notchHeight + Self.topPadding + count * Self.rowHeight + (count - 1) * Self.rowSpacing + Self.bottomPadding
        return CGSize(width: Self.width, height: height)
    }
}
