import Darwin
import Foundation

@testable import WattKit

/// In-memory ``SystemAPI``. Every result is a plain property, the I/O Registry is a small tree of numbered entries, and
/// every handle the code obtains is counted, so tests can check that each one is released.
final class FakeSystem: SystemAPI {
    /// One I/O Registry entry: its classes, parent (0 for none) and properties.
    struct Entry {
        var classes: Set<String>
        var parent: UInt32
        var properties: [String: Any]
    }

    var pages = SystemCallResult(status: 0, value: VirtualMemoryPages(anonymous: 0, purgeable: 0, wired: 0, compressed: 0))
    var sysctls: [String: SystemCallResult<Int64>] = [:]
    var interfaceBuffer = SystemCallResult(status: 0, value: [UInt8]())
    var addresses: [InterfaceAddress] = []
    var ports: [HardwarePort] = []
    var fileSystems: [MountedFileSystem] = []

    /// Name and space per mount point.
    var capacities: [String: VolumeCapacity] = [:]
    var services: [String: UInt32] = [:]
    var registry: [UInt32: Entry] = [:]

    /// The System Management Controller: its keys in index order, with type and value.
    var smcKeys: [FakeSMCKey] = []
    var smcOpenStatus: Int32 = 0

    /// Fails every call whose request's command byte is listed, with this status.
    var smcFailingCommands: [UInt8: Int32] = [:]

    /// Sets the result byte of answers for these keys, as the controller does for an unknown key.
    var smcErrorKeys: Set<String> = []

    /// Answers shorter than the structure.
    var smcTruncatesAnswers = false

    /// Reads of each key's value, and whether the connection was closed.
    private(set) var smcReads: [String: Int] = [:]
    private(set) var smcOpenConnections = 0

    /// Handles obtained minus handles released, per entry; all zero when nothing leaked.
    private(set) var retained: [UInt32: Int] = [:]

    /// Every mount point asked for its space.
    private(set) var capacityRequests: [String] = []

    // MARK: Building blocks

    /// 16 KB pages: `anonymous` 1000, `purgeable` 100, `wired` 200, `compressed` 300 → 1400 pages used of 32 GB.
    static func typical() -> FakeSystem {
        let system = FakeSystem()
        system.pages = SystemCallResult(status: 0, value: VirtualMemoryPages(anonymous: 1000, purgeable: 100, wired: 200, compressed: 300))
        system.sysctls = [
            "hw.pagesize": SystemCallResult(status: 0, value: 16384),
            "hw.memsize": SystemCallResult(status: 0, value: 34_359_738_368),
            "kern.memorystatus_vm_pressure_level": SystemCallResult(status: 0, value: 1),
            "kern.memorystatus_level": SystemCallResult(status: 0, value: 91)
        ]
        system.ports = [HardwarePort(bsdName: "en0", displayName: "Wi-Fi", type: "IEEE80211")]
        system.addresses = [Self.link(name: "en0", index: 14), Self.ipv4(name: "en0", 192, 168, 1, 20)]
        system.interfaceBuffer = SystemCallResult(status: 0, value: Self.interfaceMessage(index: 14, received: 1000, sent: 500, name: "en0"))
        system.addDisk(id: "disk0", volume: "/", name: "Macintosh HD", total: 1000, available: 400, isInternal: true)
        system.smcKeys = [FakeSMCKey(name: "Tp01", value: 55), FakeSMCKey(name: "Te01", value: 48), FakeSMCKey(name: "Tg01", value: 42)]
        return system
    }

    /// A `getifaddrs` entry with an `AF_LINK` address for `index`, up and running.
    static func link(name: String, index: UInt16, flags: UInt32 = UInt32(IFF_UP | IFF_RUNNING)) -> InterfaceAddress {
        return InterfaceAddress(name: name, flags: flags, address: [20, UInt8(AF_LINK), UInt8(index & 0xFF), UInt8(index >> 8)] + [UInt8](repeating: 0, count: 16))
    }

    static func ipv4(name: String, _ a: UInt8, _ b: UInt8, _ c: UInt8, _ d: UInt8, flags: UInt32 = UInt32(IFF_UP | IFF_RUNNING)) -> InterfaceAddress {
        return InterfaceAddress(name: name, flags: flags, address: [16, UInt8(AF_INET), 0, 0, a, b, c, d] + [UInt8](repeating: 0, count: 8))
    }

    static func ipv6(name: String, first: UInt8, second: UInt8) -> InterfaceAddress {
        var address = [UInt8](repeating: 0, count: 28)
        address[0] = 28
        address[1] = UInt8(AF_INET6)
        address[8] = first
        address[9] = second
        return InterfaceAddress(name: name, flags: UInt32(IFF_UP | IFF_RUNNING), address: address)
    }

    /// An `RTM_IFINFO2` message with the real `if_msghdr2` layout, followed by a `sockaddr_dl` carrying `name` when given.
    static func interfaceMessage(index: UInt16, received: UInt64, sent: UInt64, name: String? = nil) -> [UInt8] {
        var link: [UInt8] = []
        if let name {
            let bytes = Array(name.utf8)
            link = [UInt8(8 + bytes.count), UInt8(AF_LINK), UInt8(index & 0xFF), UInt8(index >> 8), 6, UInt8(bytes.count), 0, 0] + bytes
        }

        var header = if_msghdr2()
        header.ifm_msglen = UInt16(MemoryLayout<if_msghdr2>.size + link.count)
        header.ifm_type = UInt8(RTM_IFINFO2)
        header.ifm_index = index
        header.ifm_data.ifi_ibytes = received
        header.ifm_data.ifi_obytes = sent
        return withUnsafeBytes(of: header) { Array($0) } + link
    }

    /// A short non-interface message, as address messages in the buffer are. A `length` of 0 still writes the header.
    static func otherMessage(length: UInt16 = 20) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: max(Int(length), 4))
        bytes[0] = UInt8(length & 0xFF)
        bytes[1] = UInt8(length >> 8)
        bytes[3] = UInt8(RTM_NEWADDR)
        return bytes
    }

    /// Adds a mounted volume on a physical disk: volume media → whole disk media → driver → device.
    func addDisk(
        id: String, volume path: String, name: String?, total: Int?, available: Int?, isInternal: Bool, interconnect: String = "PCI-Express",
        read: UInt64 = 0, written: UInt64 = 0, volumeDevice: String? = nil
    ) -> Void {
        let url = URL(filePath: path)
        let device = volumeDevice ?? "\(id)s1"
        let base = UInt32(self.registry.count + 1) * 10
        self.registry[base + 3] = Entry(
            classes: ["IOBlockStorageDevice"], parent: 0,
            properties: ["Protocol Characteristics": ["Physical Interconnect": interconnect, "Physical Interconnect Location": isInternal ? "Internal" : "External"]])
        self.registry[base + 2] = Entry(
            classes: ["IOBlockStorageDriver", "IOService"], parent: base + 3,
            properties: ["Statistics": ["Bytes (Read)": NSNumber(value: read), "Bytes (Write)": NSNumber(value: written)]])
        self.registry[base + 1] = Entry(classes: ["IOMedia"], parent: base + 2, properties: ["Whole": true, "BSD Name": id])
        self.registry[base] = Entry(classes: ["IOMedia"], parent: base + 1, properties: ["Whole": false, "BSD Name": device])
        self.services[device] = base
        self.fileSystems.append(MountedFileSystem(mountPoint: path, device: "/dev/\(device)", flags: UInt32(MNT_LOCAL)))
        self.capacities[url.path(percentEncoded: false)] = VolumeCapacity(name: name, totalCapacity: total, availableForImportantUsage: available.map(Int64.init), available: available)
    }

    func setStatistics(of id: String, read: UInt64, written: UInt64) -> Void {
        for (handle, entry) in self.registry where entry.classes.contains("IOBlockStorageDriver") {
            if let parentMedia = self.registry.first(where: { $0.value.parent == handle })?.value, parentMedia.properties["BSD Name"] as? String == id {
                self.registry[handle]?.properties["Statistics"] = ["Bytes (Read)": NSNumber(value: read), "Bytes (Write)": NSNumber(value: written)]
            }
        }
    }

    // MARK: SystemAPI

    func virtualMemoryPages() -> SystemCallResult<VirtualMemoryPages> {
        return self.pages
    }

    func sysctlInteger(_ name: String) -> SystemCallResult<Int64> {
        return self.sysctls[name] ?? SystemCallResult(status: -1, value: 0)
    }

    func interfaceList() -> SystemCallResult<[UInt8]> {
        return self.interfaceBuffer
    }

    func interfaceAddresses() -> [InterfaceAddress] {
        return self.addresses
    }

    func hardwarePorts() -> [HardwarePort] {
        return self.ports
    }

    func mountedFileSystems() -> [MountedFileSystem] {
        return self.fileSystems
    }

    func volumeCapacity(of url: URL) -> VolumeCapacity {
        self.capacityRequests.append(url.path(percentEncoded: false))
        return self.capacities[url.path(percentEncoded: false)] ?? VolumeCapacity(name: nil, totalCapacity: nil, availableForImportantUsage: nil, available: nil)
    }

    func ioService(bsdName: String) -> UInt32 {
        return self.obtain(self.services[bsdName] ?? 0)
    }

    func ioParent(of entry: UInt32) -> UInt32 {
        return self.obtain(self.registry[entry]?.parent ?? 0)
    }

    func ioConforms(_ entry: UInt32, to className: String) -> Bool {
        return self.registry[entry]?.classes.contains(className) == true
    }

    func ioProperty(_ key: String, of entry: UInt32) -> Any? {
        return self.registry[entry]?.properties[key]
    }

    func ioRelease(_ entry: UInt32) -> Void {
        if entry != 0 {
            self.retained[entry, default: 0] -= 1
        }
    }

    func smcOpen() -> SystemCallResult<UInt32> {
        if self.smcOpenStatus == 0 {
            self.smcOpenConnections += 1
        }

        return SystemCallResult(status: self.smcOpenStatus, value: 7)
    }

    /// Decodes the request at the C structure's offsets (key 0, data size 28, command 42, index 44) and answers like the
    /// controller (key 0, data size 28, data type 32, result 40, value 48).
    func smcCall(_ connection: UInt32, _ request: [UInt8]) -> SystemCallResult<[UInt8]> {
        let command = request[42]
        if let status = self.smcFailingCommands[command] {
            return SystemCallResult(status: status, value: [])
        }

        var answer = [UInt8](repeating: 0, count: 80)
        let name = Self.name(Self.number(request, at: 0))
        if self.smcErrorKeys.contains(name) == true {
            answer[40] = 0x84
        }

        switch command {
            case 8:
                let index = Int(Self.number(request, at: 44))
                if index < self.smcKeys.count {
                    Self.put(Self.code(self.smcKeys[index].name), into: &answer, at: 0)
                }
                else {
                    answer[40] = 0x84
                }
            case 9:
                if name == "#KEY" {
                    Self.put(4, into: &answer, at: 28)
                    Self.put(Self.code("ui32"), into: &answer, at: 32)
                }
                else if let key = self.smcKeys.first(where: { $0.name == name }) {
                    Self.put(key.size, into: &answer, at: 28)
                    Self.put(Self.code(key.type), into: &answer, at: 32)
                }
            case 5:
                self.smcReads[name, default: 0] += 1
                if name == "#KEY" {
                    let count = UInt32(self.smcKeys.count)
                    answer.replaceSubrange(48 ..< 52, with: [UInt8(count >> 24), UInt8((count >> 16) & 0xFF), UInt8((count >> 8) & 0xFF), UInt8(count & 0xFF)])
                }
                else if let key = self.smcKeys.first(where: { $0.name == name }) {
                    Self.put(key.value.bitPattern, into: &answer, at: 48)
                }
            default:
                break
        }

        if self.smcTruncatesAnswers == true {
            return SystemCallResult(status: 0, value: Array(answer.prefix(40)))
        }

        return SystemCallResult(status: 0, value: answer)
    }

    func smcClose(_ connection: UInt32) -> Void {
        self.smcOpenConnections -= 1
    }

    private static func number(_ bytes: [UInt8], at offset: Int) -> UInt32 {
        return (0 ..< 4).reduce(0) { $0 | UInt32(bytes[offset + $1]) << (8 * UInt32($1)) }
    }

    private static func put(_ value: UInt32, into bytes: inout [UInt8], at offset: Int) -> Void {
        for index in 0 ..< 4 {
            bytes[offset + index] = UInt8((value >> (8 * UInt32(index))) & 0xFF)
        }
    }

    private static func code(_ name: String) -> UInt32 {
        return name.utf8.reduce(0) { ($0 << 8) | UInt32($1) }
    }

    private static func name(_ code: UInt32) -> String {
        return String(decoding: [24, 16, 8, 0].map { UInt8((code >> $0) & 0xFF) }, as: UTF8.self)
    }

    private func obtain(_ entry: UInt32) -> UInt32 {
        if entry != 0 {
            self.retained[entry, default: 0] += 1
        }

        return entry
    }
}
