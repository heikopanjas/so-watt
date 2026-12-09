/// Memory in one report interval (`MEM-1`, `MEM-2`).
public struct MemoryReport: Sendable, Equatable {
    /// App memory, wired and compressed memory, as Activity Monitor counts "Memory Used".
    public let usedBytes: UInt64

    /// Physical memory.
    public let totalBytes: UInt64

    /// `nil` when the level could not be read.
    public let pressure: MemoryPressure?

    /// Memory pressure as 0–100 %: 100 minus the free percentage the `memory_pressure` tool reports
    /// (`kern.memorystatus_level`); `nil` when it could not be read.
    public let pressurePercent: Double?

    public init(usedBytes: UInt64, totalBytes: UInt64, pressure: MemoryPressure?, pressurePercent: Double?) {
        self.usedBytes = usedBytes
        self.totalBytes = totalBytes
        self.pressure = pressure
        self.pressurePercent = pressurePercent
    }

    /// Used memory as a share of physical memory, 0–100.
    public var usedPercent: Double {
        return Double(self.usedBytes) / Double(max(self.totalBytes, 1)) * 100
    }
}
