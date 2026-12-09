import Foundation
import WattKit

/// How a memory pressure level reads (`MEM-2`): an SF Symbol and a label, never the colour alone.
enum PressureStatus {
    static func symbol(for pressure: MemoryPressure?) -> String {
        switch pressure {
            case .normal:
                return "checkmark.circle.fill"
            case .warning:
                return "exclamationmark.triangle.fill"
            case .critical:
                return "xmark.octagon.fill"
            case nil:
                return "questionmark.circle"
        }
    }

    static func label(for pressure: MemoryPressure?) -> String {
        switch pressure {
            case .normal:
                return String(localized: "Normal")
            case .warning:
                return String(localized: "Warning")
            case .critical:
                return String(localized: "Critical")
            case nil:
                return ValueFormat.unavailable
        }
    }
}
