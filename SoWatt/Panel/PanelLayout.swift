import CoreGraphics

/// The panel's size (`UI-7b`): one column, 700 pt wide, as tall as its rows below the notch.
enum PanelLayout {
    static let width: CGFloat = 700
    /// Tall enough for the CPU label with its three-line legend, and a two-line disk name with its legend.
    static let rowHeight: CGFloat = 62
    static let rowSpacing: CGFloat = 6
    static let labelWidth: CGFloat = 110
    static let horizontalPadding: CGFloat = 20

    /// Space between the notch and the first row, and below the last row.
    static let topPadding: CGFloat = 8
    static let bottomPadding: CGFloat = 16

    /// CPU, GPU, ANE and memory.
    static let fixedRows = 4

    /// The open panel's size for `rows` below a notch `notchHeight` tall.
    static func size(notchHeight: CGFloat, rows: PanelRows) -> CGSize {
        let count = CGFloat(Self.fixedRows + rows.interfaces.count + rows.disks.count)
        let height = notchHeight + Self.topPadding + count * Self.rowHeight + (count - 1) * Self.rowSpacing + Self.bottomPadding
        return CGSize(width: Self.width, height: height)
    }
}
