import SwiftUI
import WattKit

/// Colours on the black panel. The series hues are the dark steps of the first three categorical slots (blue, orange,
/// aqua), validated on #000000 with the dataviz palette validator: lightness, chroma, colour-blind separation (worst
/// ΔE 12.8) and contrast (≥ 3:1) all pass. Reads and writes reuse blue and orange. The status colours are the dataviz
/// status palette (good, warning, critical); they always come with a symbol and a label (`MEM-2`). Text never takes a
/// series colour.
enum ChartPalette {
    static let primaryText = Color(red: 0.937, green: 0.937, blue: 0.937)
    static let secondaryText = Color(red: 0.612, green: 0.612, blue: 0.612)
    static let plotBackground = Color.white.opacity(0.07)

    static func color(for series: ChartSeries) -> Color {
        switch series {
            case .total:
                return Color(red: 0.200, green: 0.549, blue: 0.929)
            case .efficiency:
                return Color(red: 0.906, green: 0.400, blue: 0.141)
            case .performance:
                return Color(red: 0.000, green: 0.659, blue: 0.533)
            case .read:
                return Self.color(for: .total)
            case .write:
                return Self.color(for: .efficiency)
        }
    }

    static func color(for pressure: MemoryPressure) -> Color {
        switch pressure {
            case .normal:
                return Color(red: 0.039, green: 0.675, blue: 0.137)
            case .warning:
                return Color(red: 0.984, green: 0.702, blue: 0.082)
            case .critical:
                return Color(red: 0.863, green: 0.235, blue: 0.239)
        }
    }
}
