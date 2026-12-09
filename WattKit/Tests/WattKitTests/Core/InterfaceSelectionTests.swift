import Darwin
import Testing

@testable import WattKit

struct InterfaceSelectionTests {
    private static func active(_ name: String, index: UInt16) -> [InterfaceAddress] {
        return [FakeSystem.link(name: name, index: index), FakeSystem.ipv4(name: name, 10, 0, 0, index > 255 ? 1 : UInt8(index))]
    }

    @Test func wifiFirstThenEthernetThenOthersInNumericOrder() {
        let ports = [
            HardwarePort(bsdName: "en10", displayName: "Thunderbolt Ethernet", type: "Ethernet"),
            HardwarePort(bsdName: "en7", displayName: "iPhone USB", type: "Modem"),
            HardwarePort(bsdName: "en2", displayName: "USB Ethernet", type: "Ethernet"),
            HardwarePort(bsdName: "en0", displayName: "Wi-Fi", type: "IEEE80211"),
            HardwarePort(bsdName: "en9", displayName: "Unknown", type: nil)
        ]
        let addresses = Self.active("en10", index: 16) + Self.active("en7", index: 7) + Self.active("en2", index: 2) + Self.active("en0", index: 14) + Self.active("en9", index: 9)

        let selected = InterfaceSelection.select(ports: ports, addresses: addresses)

        #expect(selected.map(\.bsdName) == ["en0", "en2", "en10", "en7"])
        #expect(selected.first == SelectedInterface(bsdName: "en0", displayName: "Wi-Fi", index: 14))
    }

    @Test func leavesOutBridgesUnnamedDownAndLinkLocalInterfaces() {
        let ports = [
            HardwarePort(bsdName: "bridge0", displayName: "Thunderbolt Bridge", type: "Bridge"),
            HardwarePort(bsdName: nil, displayName: "Nameless", type: "Ethernet"),
            HardwarePort(bsdName: "en3", displayName: nil, type: "Ethernet"),
            HardwarePort(bsdName: "en4", displayName: "Down", type: "Ethernet"),
            HardwarePort(bsdName: "en5", displayName: "Link-local only", type: "Ethernet"),
            HardwarePort(bsdName: "en6", displayName: "No addresses", type: "Ethernet"),
            HardwarePort(bsdName: "en8", displayName: "No link index", type: "Ethernet")
        ]
        let addresses =
            Self.active("bridge0", index: 30) + Self.active("en3", index: 3)
            + [FakeSystem.link(name: "en4", index: 4, flags: UInt32(IFF_UP)), FakeSystem.ipv4(name: "en4", 10, 0, 0, 4, flags: UInt32(IFF_UP))]
            + [FakeSystem.link(name: "en5", index: 5), FakeSystem.ipv4(name: "en5", 169, 254, 3, 1), FakeSystem.ipv6(name: "en5", first: 0xFE, second: 0x80)]
            + [FakeSystem.ipv4(name: "en8", 10, 0, 0, 8)]

        #expect(InterfaceSelection.select(ports: ports, addresses: addresses).isEmpty)
    }

    @Test func atMostFourInterfaces() {
        let ports = (1 ... 6).map { HardwarePort(bsdName: "en\($0)", displayName: "Ethernet \($0)", type: "Ethernet") }
        let addresses = (1 ... 6).flatMap { Self.active("en\($0)", index: UInt16($0)) }

        #expect(InterfaceSelection.select(ports: ports, addresses: addresses).count == InterfaceSelection.limit)
    }

    @Test func routableAddresses() {
        #expect(InterfaceSelection.isRoutable(FakeSystem.ipv4(name: "x", 192, 168, 1, 2).address) == true)
        #expect(InterfaceSelection.isRoutable(FakeSystem.ipv4(name: "x", 169, 254, 1, 2).address) == false)
        #expect(InterfaceSelection.isRoutable(FakeSystem.ipv4(name: "x", 169, 1, 1, 2).address) == true)
        #expect(InterfaceSelection.isRoutable(FakeSystem.ipv6(name: "x", first: 0x20, second: 0x01).address) == true)
        #expect(InterfaceSelection.isRoutable(FakeSystem.ipv6(name: "x", first: 0xFE, second: 0x80).address) == false)
        #expect(InterfaceSelection.isRoutable(FakeSystem.ipv6(name: "x", first: 0xFE, second: 0xC0).address) == true)
        #expect(InterfaceSelection.isRoutable(nil) == false)
        #expect(InterfaceSelection.isRoutable([16]) == false)
        #expect(InterfaceSelection.isRoutable([16, UInt8(AF_INET), 0]) == false)
        #expect(InterfaceSelection.isRoutable([28, UInt8(AF_INET6), 0, 0]) == false)
        #expect(InterfaceSelection.isRoutable(FakeSystem.link(name: "x", index: 1).address) == false)
    }

    @Test func linkIndexes() {
        #expect(InterfaceSelection.linkIndex(FakeSystem.link(name: "x", index: 300).address) == 300)
        #expect(InterfaceSelection.linkIndex(FakeSystem.ipv4(name: "x", 10, 0, 0, 1).address) == nil)
        #expect(InterfaceSelection.linkIndex([20, UInt8(AF_LINK)]) == nil)
        #expect(InterfaceSelection.linkIndex(nil) == nil)
    }
}
