/// The system sensors' part of one report (`WK-17`).
struct SystemReading {
    let memory: MemoryReport?
    let interfaces: [InterfaceReport]
    let disks: [DiskReport]
}
