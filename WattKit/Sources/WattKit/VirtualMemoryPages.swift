/// The page counts of `vm_statistics64` that make up "Memory Used" (`MEM-1`).
struct VirtualMemoryPages: Sendable {
    /// Anonymous (app) memory, including purgeable memory.
    let anonymous: UInt64

    /// Purgeable memory, which the system may discard, so it does not count as used.
    let purgeable: UInt64
    let wired: UInt64
    let compressed: UInt64
}
