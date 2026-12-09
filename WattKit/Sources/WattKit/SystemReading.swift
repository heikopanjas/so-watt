/// The system sensors' part of one report (`WK-17`).
struct SystemReading {
    let memory: MemoryReport?
    let interfaces: [InterfaceReport]
    let disks: [DiskReport]

    /// The hottest reading of the CPU and the GPU in °C (`TMP-1`).
    let temperatures: [Processor: Double]
}
