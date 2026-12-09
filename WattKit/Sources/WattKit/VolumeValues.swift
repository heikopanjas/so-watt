import Foundation

/// A local volume on a disk device, with its name and space (`DSK-1`).
struct VolumeValues {
    let url: URL

    /// For example `/dev/disk3s1`.
    let device: String
    let capacity: VolumeCapacity
}
