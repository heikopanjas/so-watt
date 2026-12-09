import Foundation

/// Finds a volume's physical disk and reads its counters in the I/O Registry (`DS-2`).
///
/// From the volume's `IOMedia` the walk goes up the service plane to the `IOBlockStorageDriver`. The last whole
/// `IOMedia` on the way is the physical disk: an APFS volume passes its synthesized container disk first, then the
/// physical store, so the physical disk is the one closest to the driver.
enum DiskLocator {
    private static let driverClass = "IOBlockStorageDriver"
    private static let mediaClass = "IOMedia"
    private static let virtualInterconnect = "Virtual Interface"
    private static let internalLocation = "Internal"

    /// `nil` when the device has no entry or no driver above it.
    static func device(forVolumeDevice bsdName: String, api: any SystemAPI) -> DiskDevice? {
        var entry = api.ioService(bsdName: bsdName)
        var wholeDisk: String?
        while entry != 0 {
            if api.ioConforms(entry, to: Self.driverClass) == true {
                return Self.device(driver: entry, wholeDisk: wholeDisk, api: api)
            }

            if let name = Self.wholeDiskName(of: entry, api: api) {
                wholeDisk = name
            }

            let parent = api.ioParent(of: entry)
            api.ioRelease(entry)
            entry = parent
        }

        return nil
    }

    /// The disk's bytes read (`first`) and written (`second`) since boot; `nil` when its statistics are unavailable.
    static func counters(driver: UInt32, api: any SystemAPI) -> ThroughputMeter.Counters? {
        guard let statistics = api.ioProperty("Statistics", of: driver) as? [String: Any] else {
            return nil
        }

        guard let read = statistics["Bytes (Read)"] as? NSNumber else {
            return nil
        }

        guard let written = statistics["Bytes (Write)"] as? NSNumber else {
            return nil
        }

        return ThroughputMeter.Counters(first: read.uint64Value, second: written.uint64Value)
    }

    private static func device(driver: UInt32, wholeDisk: String?, api: any SystemAPI) -> DiskDevice? {
        guard let wholeDisk else {
            api.ioRelease(driver)
            return nil
        }

        // The driver's provider is the block storage device, which describes how the disk is connected.
        let provider = api.ioParent(of: driver)
        let characteristics = api.ioProperty("Protocol Characteristics", of: provider) as? [String: Any]
        api.ioRelease(provider)
        let interconnect = characteristics?["Physical Interconnect"] as? String
        let location = characteristics?["Physical Interconnect Location"] as? String
        return DiskDevice(id: wholeDisk, driver: driver, isVirtual: interconnect == Self.virtualInterconnect, isInternal: location == Self.internalLocation)
    }

    private static func wholeDiskName(of entry: UInt32, api: any SystemAPI) -> String? {
        guard api.ioConforms(entry, to: Self.mediaClass) == true else {
            return nil
        }

        guard api.ioProperty("Whole", of: entry) as? Bool == true else {
            return nil
        }

        return api.ioProperty("BSD Name", of: entry) as? String
    }
}
