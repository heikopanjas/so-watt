/// A physical disk chosen for display (`DSK-1`), with its main volume's space as of the last refresh.
struct SelectedDisk {
    let id: String
    let name: String

    /// Retained `IOBlockStorageDriver`; released when the disk list is refreshed or the sampler goes away.
    let driver: UInt32

    let usedBytes: UInt64?
    let totalBytes: UInt64?
}
