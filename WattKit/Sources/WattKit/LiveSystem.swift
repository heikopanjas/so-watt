import Darwin
import Foundation
import IOKit
import SystemConfiguration

/// ``SystemAPI`` backed by the system. Each method forwards calls and returns their raw results without deciding
/// anything (`DM-1`).
struct LiveSystem: SystemAPI {
    private static let capacityKeys: Set<URLResourceKey> = [
        .volumeLocalizedNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey
    ]

    /// The `AppleSMC` user client's method that takes and returns one `SMCKeyData` structure.
    private static let smcSelector: UInt32 = 2

    /// Obtained once: each `mach_host_self()` call adds a send right that would otherwise have to be released.
    private static let host = mach_host_self()

    func virtualMemoryPages() -> SystemCallResult<VirtualMemoryPages> {
        var statistics = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let status = withUnsafeMutablePointer(to: &statistics) { pointer in
            return pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics64(Self.host, HOST_VM_INFO64, $0, &count) }
        }
        let pages = VirtualMemoryPages(
            anonymous: UInt64(statistics.internal_page_count),
            purgeable: UInt64(statistics.purgeable_count),
            wired: UInt64(statistics.wire_count),
            compressed: UInt64(statistics.compressor_page_count)
        )
        return SystemCallResult(status: status, value: pages)
    }

    func sysctlInteger(_ name: String) -> SystemCallResult<Int64> {
        // An `int` value fills the low four bytes; the rest stays 0.
        var value: Int64 = 0
        var size = MemoryLayout<Int64>.size
        let status = sysctlbyname(name, &value, &size, nil, 0)
        return SystemCallResult(status: status, value: value)
    }

    func interfaceList() -> SystemCallResult<[UInt8]> {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var length = 0
        sysctl(&mib, UInt32(mib.count), nil, &length, nil, 0)
        // Room for interfaces that come up between the two calls, such as a VPN tunnel.
        length += length / 4
        var buffer = [UInt8](repeating: 0, count: length)
        let status = sysctl(&mib, UInt32(mib.count), &buffer, &length, nil, 0)
        return SystemCallResult(status: status, value: Array(buffer.prefix(length)))
    }

    func interfaceAddresses() -> [InterfaceAddress] {
        var first: UnsafeMutablePointer<ifaddrs>?
        getifaddrs(&first)
        defer {
            freeifaddrs(first)
        }

        var addresses: [InterfaceAddress] = []
        var cursor = first
        while let entry = cursor {
            let address = entry.pointee.ifa_addr.map { Array(UnsafeRawBufferPointer(start: $0, count: Int($0.pointee.sa_len))) }
            addresses.append(InterfaceAddress(name: String(cString: entry.pointee.ifa_name), flags: entry.pointee.ifa_flags, address: address))
            cursor = entry.pointee.ifa_next
        }

        return addresses
    }

    func hardwarePorts() -> [HardwarePort] {
        let interfaces = SCNetworkInterfaceCopyAll()
        return (0 ..< CFArrayGetCount(interfaces)).map { index in
            let interface = unsafeBitCast(CFArrayGetValueAtIndex(interfaces, index), to: SCNetworkInterface.self)
            return HardwarePort(
                bsdName: SCNetworkInterfaceGetBSDName(interface) as String?,
                displayName: SCNetworkInterfaceGetLocalizedDisplayName(interface) as String?,
                type: SCNetworkInterfaceGetInterfaceType(interface) as String?
            )
        }
    }

    func mountedFileSystems() -> [MountedFileSystem] {
        let count = getfsstat(nil, 0, MNT_NOWAIT)
        // Room for file systems mounted between the two calls.
        var buffer: [statfs] = Array(repeating: statfs(), count: Int(max(count, 0)) + 8)
        let filled = buffer.withUnsafeMutableBufferPointer { pointer in
            return getfsstat(pointer.baseAddress, Int32(pointer.count * MemoryLayout<statfs>.stride), MNT_NOWAIT)
        }
        return buffer.prefix(Int(max(filled, 0))).map { fileSystem in
            return MountedFileSystem(mountPoint: Self.string(fileSystem.f_mntonname), device: Self.string(fileSystem.f_mntfromname), flags: fileSystem.f_flags)
        }
    }

    func volumeCapacity(of url: URL) -> VolumeCapacity {
        let values = try? url.resourceValues(forKeys: Self.capacityKeys)
        return VolumeCapacity(
            name: values?.volumeLocalizedName,
            totalCapacity: values?.volumeTotalCapacity,
            availableForImportantUsage: values?.volumeAvailableCapacityForImportantUsage,
            available: values?.volumeAvailableCapacity
        )
    }

    func ioService(bsdName: String) -> UInt32 {
        return IOServiceGetMatchingService(kIOMainPortDefault, IOBSDNameMatching(kIOMainPortDefault, 0, bsdName))
    }

    func ioParent(of entry: UInt32) -> UInt32 {
        var parent: io_registry_entry_t = 0
        IORegistryEntryGetParentEntry(entry, kIOServicePlane, &parent)
        return parent
    }

    func ioConforms(_ entry: UInt32, to className: String) -> Bool {
        return IOObjectConformsTo(entry, className) != 0
    }

    func ioProperty(_ key: String, of entry: UInt32) -> Any? {
        return IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }

    func ioRelease(_ entry: UInt32) -> Void {
        IOObjectRelease(entry)
    }

    func smcOpen() -> SystemCallResult<UInt32> {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        var connection: io_connect_t = 0
        let status = IOServiceOpen(service, mach_task_self_, 0, &connection)
        IOObjectRelease(service)
        return SystemCallResult(status: status, value: connection)
    }

    func smcCall(_ connection: UInt32, _ request: [UInt8]) -> SystemCallResult<[UInt8]> {
        var answer = [UInt8](repeating: 0, count: request.count)
        var size = answer.count
        let status = IOConnectCallStructMethod(connection, Self.smcSelector, request, request.count, &answer, &size)
        return SystemCallResult(status: status, value: answer)
    }

    func smcClose(_ connection: UInt32) -> Void {
        IOServiceClose(connection)
    }

    /// A fixed-size C string field, such as `f_mntonname`, up to its terminating zero.
    private static func string<Field>(_ field: Field) -> String {
        return withUnsafeBytes(of: field) { bytes in
            return String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
    }
}
