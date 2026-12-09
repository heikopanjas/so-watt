import Darwin
import Foundation
import Testing

@testable import WattKit

struct SystemSamplerTests {
    private static let start = ContinuousClock.now

    private static func at(_ milliseconds: Int) -> ContinuousClock.Instant {
        return Self.start.advanced(by: .milliseconds(milliseconds))
    }

    @Test func firstSampleHasValuesButNoRates() throws {
        let sampler = SystemSampler(api: FakeSystem.typical())

        let reading = sampler.sample(at: Self.at(0))

        #expect(try #require(reading.memory).usedBytes == 1400 * 16384)
        #expect(reading.interfaces == [InterfaceReport(id: "en0", name: "Wi-Fi", downloadBytesPerSecond: nil, uploadBytesPerSecond: nil)])
        #expect(reading.disks == [DiskReport(id: "disk0", name: "Macintosh HD", usedBytes: 600, totalBytes: 1000, readBytesPerSecond: nil, writeBytesPerSecond: nil)])
    }

    @Test func laterSamplesHaveRates() {
        let system = FakeSystem.typical()
        let sampler = SystemSampler(api: system)
        _ = sampler.sample(at: Self.at(0))
        system.interfaceBuffer = SystemCallResult(status: 0, value: FakeSystem.interfaceMessage(index: 14, received: 3000, sent: 1500, name: "en0"))
        system.setStatistics(of: "disk0", read: 4000, written: 2000)

        let reading = sampler.sample(at: Self.at(1000))

        #expect(reading.interfaces.first?.downloadBytesPerSecond == 2000)
        #expect(reading.interfaces.first?.uploadBytesPerSecond == 1000)
        #expect(reading.disks.first?.readBytesPerSecond == 4000)
        #expect(reading.disks.first?.writeBytesPerSecond == 2000)
    }

    @Test func missingCountersAreUnavailable() {
        let system = FakeSystem.typical()
        let sampler = SystemSampler(api: system)
        _ = sampler.sample(at: Self.at(0))
        system.interfaceBuffer = SystemCallResult(status: -1, value: [])
        system.registry = system.registry.mapValues { entry in
            var entry = entry
            entry.properties["Statistics"] = nil
            return entry
        }

        let reading = sampler.sample(at: Self.at(1000))

        #expect(reading.interfaces.first?.downloadBytesPerSecond == nil)
        #expect(reading.disks.first?.readBytesPerSecond == nil)
    }

    @Test func listsRefreshEveryFiveSeconds() {
        let system = FakeSystem.typical()
        let sampler = SystemSampler(api: system)
        _ = sampler.sample(at: Self.at(0))
        system.addDisk(id: "disk4", volume: "/Volumes/Backup", name: "Backup", total: 100, available: 50, isInternal: false)
        system.ports.append(HardwarePort(bsdName: "en10", displayName: "Thunderbolt Ethernet", type: "Ethernet"))
        system.addresses += [FakeSystem.link(name: "en10", index: 16), FakeSystem.ipv4(name: "en10", 10, 0, 0, 2)]

        #expect(sampler.sample(at: Self.at(4999)).disks.count == 1)

        let refreshed = sampler.sample(at: Self.at(5000))

        #expect(refreshed.disks.map(\.name) == ["Macintosh HD", "Backup"])
        #expect(refreshed.interfaces.map(\.name) == ["Wi-Fi", "Thunderbolt Ethernet"])
    }

    @Test func releasesEveryRegistryHandle() {
        let system = FakeSystem.typical()
        system.addDisk(id: "disk0", volume: "/System/Volumes/Data", name: "Data", total: 1000, available: 400, isInternal: true, volumeDevice: "disk0s2")
        system.addDisk(id: "disk9", volume: "/Volumes/Image", name: "Image", total: 10, available: 5, isInternal: false, interconnect: "Virtual Interface")
        var sampler: SystemSampler? = SystemSampler(api: system)
        _ = sampler?.sample(at: Self.at(0))
        _ = sampler?.sample(at: Self.at(6000))

        sampler = nil

        #expect(system.retained.values.allSatisfy { $0 == 0 })
    }

    @Test func networkAndHiddenFileSystemsAreNotAskedForTheirSpace() {
        let system = FakeSystem()
        system.fileSystems = [
            MountedFileSystem(mountPoint: "/Volumes/Share", device: "//nas/share", flags: 0),
            MountedFileSystem(mountPoint: "/System/Volumes/Data", device: "/dev/disk3s1", flags: UInt32(MNT_LOCAL | MNT_DONTBROWSE))
        ]

        #expect(SystemSampler(api: system).sample(at: Self.at(0)).disks.isEmpty)
        #expect(system.capacityRequests.isEmpty)
    }

    @Test func failedInterfaceReadSkipsOneSecondOnly() {
        let system = FakeSystem.typical()
        let sampler = SystemSampler(api: system)
        _ = sampler.sample(at: Self.at(0))
        system.interfaceBuffer = SystemCallResult(status: -1, value: [])

        #expect(sampler.sample(at: Self.at(1000)).interfaces.first?.downloadBytesPerSecond == nil)

        system.interfaceBuffer = SystemCallResult(status: 0, value: FakeSystem.interfaceMessage(index: 14, received: 5000, sent: 500, name: "en0"))

        // 4000 bytes over the two seconds since the last good reading.
        #expect(sampler.sample(at: Self.at(2000)).interfaces.first?.downloadBytesPerSecond == 2000)
    }

    @Test func reusedIndexOfAnotherInterfaceIsUnavailable() {
        let system = FakeSystem.typical()
        let sampler = SystemSampler(api: system)
        _ = sampler.sample(at: Self.at(0))
        system.interfaceBuffer = SystemCallResult(status: 0, value: FakeSystem.interfaceMessage(index: 14, received: 9000, sent: 900, name: "en7"))

        #expect(sampler.sample(at: Self.at(1000)).interfaces.first?.downloadBytesPerSecond == nil)
    }

    @Test func messageWithoutNameStillCounts() {
        let system = FakeSystem.typical()
        system.interfaceBuffer = SystemCallResult(status: 0, value: FakeSystem.interfaceMessage(index: 14, received: 1000, sent: 500))
        let sampler = SystemSampler(api: system)
        _ = sampler.sample(at: Self.at(0))
        system.interfaceBuffer = SystemCallResult(status: 0, value: FakeSystem.interfaceMessage(index: 14, received: 2000, sent: 500))

        #expect(sampler.sample(at: Self.at(1000)).interfaces.first?.downloadBytesPerSecond == 1000)
    }
}
