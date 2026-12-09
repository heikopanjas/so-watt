import Darwin
import Foundation

/// Which disks get a row (`DSK-1`, `DSK-2`): local, browsable volumes on physical disks, one row per disk under its main
/// volume (`/` for the startup disk, else the largest volume). The startup disk comes first, then other internal disks,
/// then by name; at most ``limit``.
enum DiskSelection {
    static let limit = 4

    private static let devicePrefix = "/dev/"
    private static let diskPrefix = "/dev/disk"
    private static let rootPath = "/"

    /// Whether a file system may be a volume on a physical disk: local, browsable and mounted from a disk device. Network
    /// volumes and hidden system volumes fail this, decided from the mount flags alone, without asking the volume.
    static func isCandidate(_ fileSystem: MountedFileSystem) -> Bool {
        guard fileSystem.flags & UInt32(MNT_LOCAL) != 0 else {
            return false
        }

        guard fileSystem.flags & UInt32(MNT_DONTBROWSE) == 0 else {
            return false
        }

        return fileSystem.device.hasPrefix(Self.diskPrefix)
    }

    /// The BSD name of a file system's device, for example `disk3s1` for `/dev/disk3s1`.
    static func bsdName(of fileSystem: MountedFileSystem) -> String {
        return String(fileSystem.device.dropFirst(Self.devicePrefix.count))
    }

    /// The positions in `located` of the volumes that get a row, in display order. Disk images are left out.
    static func chosenIndices(_ located: [(volume: VolumeValues, device: DiskDevice)]) -> [Int] {
        let physical = located.indices.filter { located[$0].device.isVirtual == false }
        let byDisk = Dictionary(grouping: physical) { located[$0].device.id }
        let mainVolumes = byDisk.values.compactMap { indices in
            return indices.max { Self.isLessMain(located[$0].volume, than: located[$1].volume) }
        }
        let sorted = mainVolumes.sorted { lhs, rhs in
            return Self.isListedBefore(located[lhs], located[rhs])
        }
        return Array(sorted.prefix(Self.limit))
    }

    static func disk(volume: VolumeValues, device: DiskDevice) -> SelectedDisk {
        let space = Self.space(of: volume)
        return SelectedDisk(id: device.id, name: volume.capacity.name ?? device.id, driver: device.driver, usedBytes: space.used, totalBytes: space.total)
    }

    /// The root volume is the main volume of its disk; otherwise the largest one is.
    private static func isLessMain(_ lhs: VolumeValues, than rhs: VolumeValues) -> Bool {
        if Self.isRoot(lhs) != Self.isRoot(rhs) {
            return Self.isRoot(rhs)
        }

        return (lhs.capacity.totalCapacity ?? 0) < (rhs.capacity.totalCapacity ?? 0)
    }

    /// The startup disk first, then internal disks, then by name; the disk ID settles equal names, so rows keep their order.
    private static func isListedBefore(_ lhs: (volume: VolumeValues, device: DiskDevice), _ rhs: (volume: VolumeValues, device: DiskDevice)) -> Bool {
        if Self.isRoot(lhs.volume) != Self.isRoot(rhs.volume) {
            return Self.isRoot(lhs.volume)
        }

        if lhs.device.isInternal != rhs.device.isInternal {
            return lhs.device.isInternal
        }

        let order = (lhs.volume.capacity.name ?? lhs.device.id).localizedStandardCompare(rhs.volume.capacity.name ?? rhs.device.id)
        if order != .orderedSame {
            return order == .orderedAscending
        }

        return lhs.device.id.localizedStandardCompare(rhs.device.id) == .orderedAscending
    }

    private static func isRoot(_ volume: VolumeValues) -> Bool {
        return volume.url.path(percentEncoded: false) == Self.rootPath
    }

    /// Used is total minus available, counting purgeable data as available like Finder.
    private static func space(of volume: VolumeValues) -> (used: UInt64?, total: UInt64?) {
        guard let total = volume.capacity.totalCapacity else {
            return (nil, nil)
        }

        guard let available = volume.capacity.availableForImportantUsage.map(Int.init) ?? volume.capacity.available else {
            return (nil, UInt64(max(total, 0)))
        }

        return (UInt64(max(total - available, 0)), UInt64(max(total, 0)))
    }
}
