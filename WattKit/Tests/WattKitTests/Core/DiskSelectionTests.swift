import Darwin
import Foundation
import Testing

@testable import WattKit

struct DiskSelectionTests {
    private static func volume(_ path: String, name: String?, total: Int?, important: Int64? = nil, available: Int? = nil) -> VolumeValues {
        return VolumeValues(
            url: URL(filePath: path), device: "/dev/disk4s1",
            capacity: VolumeCapacity(name: name, totalCapacity: total, availableForImportantUsage: important, available: available))
    }

    private static func device(_ id: String, isInternal: Bool = false, isVirtual: Bool = false) -> DiskDevice {
        return DiskDevice(id: id, driver: 1, isVirtual: isVirtual, isInternal: isInternal)
    }

    @Test func candidatesAreLocalBrowsableDiskFileSystems() {
        let local = UInt32(MNT_LOCAL)

        #expect(DiskSelection.isCandidate(MountedFileSystem(mountPoint: "/Volumes/Backup", device: "/dev/disk4s1", flags: local)) == true)
        #expect(DiskSelection.isCandidate(MountedFileSystem(mountPoint: "/Volumes/Share", device: "//server/share", flags: 0)) == false)
        #expect(DiskSelection.isCandidate(MountedFileSystem(mountPoint: "/Volumes/Odd", device: "/dev/disk4s2", flags: 0)) == false)
        #expect(DiskSelection.isCandidate(MountedFileSystem(mountPoint: "/System/Volumes/Data", device: "/dev/disk3s1", flags: local | UInt32(MNT_DONTBROWSE))) == false)
        #expect(DiskSelection.isCandidate(MountedFileSystem(mountPoint: "/dev", device: "devfs", flags: local)) == false)
        #expect(DiskSelection.bsdName(of: MountedFileSystem(mountPoint: "/", device: "/dev/disk3s3s1", flags: local)) == "disk3s3s1")
    }

    @Test func oneRowPerDiskUnderItsMainVolume() {
        let located = [
            (Self.volume("/Volumes/Small", name: "Small", total: 10), Self.device("disk4")),
            (Self.volume("/Volumes/Large", name: "Large", total: 90), Self.device("disk4")),
            (Self.volume("/System/Volumes/Data", name: "Data", total: 500), Self.device("disk0", isInternal: true)),
            (Self.volume("/", name: "Macintosh HD", total: 500), Self.device("disk0", isInternal: true)),
            (Self.volume("/Volumes/Image", name: "Image", total: 5), Self.device("disk9", isVirtual: true))
        ]

        #expect(DiskSelection.chosenIndices(located) == [3, 1])
    }

    @Test func startupDiskFirstThenInternalThenByName() {
        let located = [
            (Self.volume("/Volumes/Archive", name: "Archive", total: 1), Self.device("disk6")),
            (Self.volume("/Volumes/EOS_DIGITAL", name: "EOS_DIGITAL", total: 1), Self.device("disk5", isInternal: true)),
            (Self.volume("/", name: "Macintosh HD", total: 1), Self.device("disk0", isInternal: true))
        ]

        #expect(DiskSelection.chosenIndices(located) == [2, 1, 0])
    }

    @Test func equalNamesKeepTheirOrderByDiskID() {
        let located = [
            (Self.volume("/Volumes/Untitled 1", name: "Untitled", total: 1), Self.device("disk12")),
            (Self.volume("/Volumes/Untitled", name: "Untitled", total: 1), Self.device("disk4"))
        ]

        #expect(DiskSelection.chosenIndices(located) == [1, 0])
    }

    @Test func volumeOfUnknownSizeIsNeverTheMainVolume() {
        let located = [
            (Self.volume("/Volumes/A", name: "A", total: nil), Self.device("disk4")),
            (Self.volume("/Volumes/B", name: "B", total: 5), Self.device("disk4")),
            (Self.volume("/Volumes/C", name: "C", total: nil), Self.device("disk4"))
        ]

        #expect(DiskSelection.chosenIndices(located) == [1])
    }

    @Test func externalDisksByNameAndAtMostFour() {
        let names: [String] = ["Zeta", "Alpha", "Gamma", "Beta", "Epsilon"]
        let located = names.enumerated().map { index, name in
            return (Self.volume("/Volumes/\(name)", name: name, total: 1), Self.device("disk\(index + 4)"))
        }
        let unnamed = [(Self.volume("/Volumes/X", name: nil, total: nil), Self.device("disk20")), (Self.volume("/Volumes/Y", name: nil, total: 1), Self.device("disk21"))]

        #expect(DiskSelection.chosenIndices(located).map { names[$0] } == ["Alpha", "Beta", "Epsilon", "Gamma"])
        #expect(DiskSelection.chosenIndices(unnamed) == [0, 1])
    }

    @Test func spaceCountsPurgeableAsAvailable() {
        let device = Self.device("disk4")

        let important = DiskSelection.disk(volume: Self.volume("/Volumes/A", name: "A", total: 100, important: 70, available: 40), device: device)
        let plain = DiskSelection.disk(volume: Self.volume("/Volumes/B", name: nil, total: 100, available: 40), device: device)
        let unknownFree = DiskSelection.disk(volume: Self.volume("/Volumes/C", name: "C", total: 100), device: device)
        let unknownTotal = DiskSelection.disk(volume: Self.volume("/Volumes/D", name: "D", total: nil, available: 40), device: device)

        #expect(important.usedBytes == 30)
        #expect(important.totalBytes == 100)
        #expect(plain.usedBytes == 60)
        #expect(plain.name == "disk4")
        #expect(unknownFree.usedBytes == nil)
        #expect(unknownFree.totalBytes == 100)
        #expect(unknownTotal.usedBytes == nil)
        #expect(unknownTotal.totalBytes == nil)
    }

    @Test func diskReportShare() {
        #expect(DiskReport(id: "d", name: "D", usedBytes: 25, totalBytes: 100, readBytesPerSecond: nil, writeBytesPerSecond: nil).usedPercent == 25)
        #expect(DiskReport(id: "d", name: "D", usedBytes: nil, totalBytes: 100, readBytesPerSecond: nil, writeBytesPerSecond: nil).usedPercent == nil)
        #expect(DiskReport(id: "d", name: "D", usedBytes: 5, totalBytes: nil, readBytesPerSecond: nil, writeBytesPerSecond: nil).usedPercent == nil)
    }
}
