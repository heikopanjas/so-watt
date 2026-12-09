import Foundation
import Testing

@testable import WattKit

struct DiskLocatorTests {
    @Test func walksFromTheVolumeToThePhysicalDisk() throws {
        let system = FakeSystem()
        system.addDisk(id: "disk0", volume: "/", name: "Macintosh HD", total: 1, available: 1, isInternal: true, interconnect: "Apple Fabric")

        let device = try #require(DiskLocator.device(forVolumeDevice: "disk0s1", api: system))

        #expect(device.id == "disk0")
        #expect(device.isInternal == true)
        #expect(device.isVirtual == false)
        system.ioRelease(device.driver)
        #expect(system.retained.values.allSatisfy { $0 == 0 })
    }

    @Test func recognisesDiskImagesAndExternalDisks() throws {
        let system = FakeSystem()
        system.addDisk(id: "disk9", volume: "/Volumes/Image", name: "Image", total: 1, available: 1, isInternal: false, interconnect: "Virtual Interface")

        let device = try #require(DiskLocator.device(forVolumeDevice: "disk9s1", api: system))

        #expect(device.isVirtual == true)
        #expect(device.isInternal == false)
        system.ioRelease(device.driver)
    }

    @Test func unknownDeviceHasNoDisk() {
        #expect(DiskLocator.device(forVolumeDevice: "disk42s1", api: FakeSystem()) == nil)
    }

    @Test func walkWithoutDriverReleasesEverything() {
        let system = FakeSystem()
        system.registry[5] = FakeSystem.Entry(classes: ["IOMedia"], parent: 6, properties: ["Whole": true, "BSD Name": "disk5"])
        system.registry[6] = FakeSystem.Entry(classes: ["IOService"], parent: 0, properties: [:])
        system.services["disk5"] = 5

        #expect(DiskLocator.device(forVolumeDevice: "disk5", api: system) == nil)
        #expect(system.retained.values.allSatisfy { $0 == 0 })
    }

    @Test func driverWithoutWholeDiskIsReleased() {
        let system = FakeSystem()
        system.registry[5] = FakeSystem.Entry(classes: ["IOMedia"], parent: 6, properties: ["Whole": false, "BSD Name": "disk5s1"])
        system.registry[6] = FakeSystem.Entry(classes: ["IOBlockStorageDriver"], parent: 0, properties: [:])
        system.services["disk5s1"] = 5

        #expect(DiskLocator.device(forVolumeDevice: "disk5s1", api: system) == nil)
        #expect(system.retained.values.allSatisfy { $0 == 0 })
    }

    @Test func readsTheDriversCounters() {
        let system = FakeSystem()
        system.registry[1] = FakeSystem.Entry(classes: [], parent: 0, properties: ["Statistics": ["Bytes (Read)": NSNumber(value: 10), "Bytes (Write)": NSNumber(value: 20)]])
        system.registry[2] = FakeSystem.Entry(classes: [], parent: 0, properties: [:])
        system.registry[3] = FakeSystem.Entry(classes: [], parent: 0, properties: ["Statistics": ["Bytes (Write)": NSNumber(value: 20)]])
        system.registry[4] = FakeSystem.Entry(classes: [], parent: 0, properties: ["Statistics": ["Bytes (Read)": NSNumber(value: 10)]])

        #expect(DiskLocator.counters(driver: 1, api: system) == ThroughputMeter.Counters(first: 10, second: 20))
        #expect(DiskLocator.counters(driver: 2, api: system) == nil)
        #expect(DiskLocator.counters(driver: 3, api: system) == nil)
        #expect(DiskLocator.counters(driver: 4, api: system) == nil)
    }
}
