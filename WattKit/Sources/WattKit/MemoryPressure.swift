/// macOS's memory pressure level (`MEM-2`), from `kern.memorystatus_vm_pressure_level`.
public enum MemoryPressure: Sendable, Equatable {
    case normal
    case warning
    case critical

    /// The kernel's level: 1 normal, 2 warning, 4 critical; `nil` for any other value.
    init?(level: Int64) {
        switch level {
            case 1:
                self = .normal
            case 2:
                self = .warning
            case 4:
                self = .critical
            default:
                return nil
        }
    }
}
