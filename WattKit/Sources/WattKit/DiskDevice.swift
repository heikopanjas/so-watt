/// The physical disk a volume lives on, found in the I/O Registry.
struct DiskDevice {
    /// The whole disk's BSD name, for example `disk0`.
    let id: String

    /// The disk's `IOBlockStorageDriver`, which holds its read and write counters. Retained; release it when done.
    let driver: UInt32

    /// A disk image rather than a physical disk (Physical Interconnect "Virtual Interface", `DSK-2`).
    let isVirtual: Bool

    /// Built into the Mac (Physical Interconnect Location "Internal").
    let isInternal: Bool
}
