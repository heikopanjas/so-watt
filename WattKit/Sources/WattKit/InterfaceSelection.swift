import Darwin
import Foundation

/// Which network interfaces get a row (`NET-2`): hardware ports that are up and running and have an address that is not
/// link-local. Bridges are left out; loopback, tunnels, AWDL and access-point interfaces are not hardware ports. Wi-Fi
/// comes first, then Ethernet, then the rest; at most ``limit``.
enum InterfaceSelection {
    static let limit = 4

    private static let upAndRunning = UInt32(IFF_UP | IFF_RUNNING)
    private static let bridgeType = "Bridge"
    private static let typeOrder = ["IEEE80211", "Ethernet"]

    static func select(ports: [HardwarePort], addresses: [InterfaceAddress]) -> [SelectedInterface] {
        let addressesByName = Dictionary(grouping: addresses, by: \.name)
        let candidates = ports.compactMap { Self.candidate($0, addressesByName: addressesByName) }
        let sorted = candidates.sorted { lhs, rhs in
            if lhs.rank != rhs.rank {
                return lhs.rank < rhs.rank
            }

            return lhs.interface.bsdName.compare(rhs.interface.bsdName, options: .numeric) == .orderedAscending
        }
        return Array(sorted.prefix(Self.limit).map(\.interface))
    }

    private static func candidate(_ port: HardwarePort, addressesByName: [String: [InterfaceAddress]]) -> (rank: Int, interface: SelectedInterface)? {
        guard let bsdName = port.bsdName else {
            return nil
        }

        guard let displayName = port.displayName else {
            return nil
        }

        guard port.type != Self.bridgeType else {
            return nil
        }

        guard let entries = addressesByName[bsdName] else {
            return nil
        }

        guard entries.contains(where: { $0.flags & Self.upAndRunning == Self.upAndRunning }) == true else {
            return nil
        }

        guard entries.contains(where: { Self.isRoutable($0.address) }) == true else {
            return nil
        }

        guard let index = entries.lazy.compactMap({ Self.linkIndex($0.address) }).first else {
            return nil
        }

        return (Self.rank(of: port.type), SelectedInterface(bsdName: bsdName, displayName: displayName, index: index))
    }

    private static func rank(of type: String?) -> Int {
        guard let type else {
            return Self.typeOrder.count
        }

        guard let rank = Self.typeOrder.firstIndex(of: type) else {
            return Self.typeOrder.count
        }

        return rank
    }

    /// An IPv4 address outside 169.254.0.0/16 or an IPv6 address outside fe80::/10. The bytes are a `sockaddr`: length,
    /// family, then the family's fields.
    static func isRoutable(_ address: [UInt8]?) -> Bool {
        guard let address else {
            return false
        }

        guard address.count >= 2 else {
            return false
        }

        switch Int32(address[1]) {
            case AF_INET:
                // sockaddr_in: the address starts at byte 4.
                guard address.count >= 8 else {
                    return false
                }

                return (address[4] == 169 && address[5] == 254) == false
            case AF_INET6:
                // sockaddr_in6: the address starts at byte 8.
                guard address.count >= 24 else {
                    return false
                }

                return (address[8] == 0xFE && address[9] & 0xC0 == 0x80) == false
            default:
                return false
        }
    }

    /// The interface index of an `AF_LINK` address (`sockaddr_dl`, index at bytes 2–3), else `nil`.
    static func linkIndex(_ address: [UInt8]?) -> UInt16? {
        guard let address else {
            return nil
        }

        guard address.count >= 4 else {
            return nil
        }

        guard Int32(address[1]) == AF_LINK else {
            return nil
        }

        return UInt16(address[2]) | UInt16(address[3]) << 8
    }
}
