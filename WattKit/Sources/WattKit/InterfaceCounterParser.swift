import Darwin

/// Reads the per-interface counters from a `NET_RT_IFLIST2` buffer (`DS-2`).
///
/// The buffer is a sequence of routing messages, each starting with its length (2 bytes) and, at byte 3, its type.
/// Interface messages (`RTM_IFINFO2`) are `if_msghdr2` with 64-bit counters; address messages are shorter and skipped.
/// Only the length and type are read before the type is known, so a short message at the end is never read past. An
/// interface message is followed by its link address (`sockaddr_dl`), which carries the interface's name.
enum InterfaceCounterParser {
    private static let typeOffset = 3

    /// In `sockaddr_dl`: the name's length at byte 5, the name itself from byte 8.
    private static let nameLengthOffset = 5
    private static let nameOffset = 8

    /// The counters by interface index; `nil` when the call failed.
    static func counters(in result: SystemCallResult<[UInt8]>) -> [UInt16: InterfaceCounters]? {
        guard result.status == 0 else {
            return nil
        }

        let bytes = result.value
        let headerSize = MemoryLayout<if_msghdr2>.size
        var counters: [UInt16: InterfaceCounters] = [:]
        var offset = 0
        while offset + Self.typeOffset < bytes.count {
            let length = Int(bytes.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: UInt16.self) })
            guard length > 0 else {
                break
            }

            if Int32(bytes[offset + Self.typeOffset]) == RTM_IFINFO2 {
                if offset + headerSize <= bytes.count {
                    let header = bytes.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self) }
                    let name = Self.name(in: bytes, at: offset + headerSize, end: min(offset + length, bytes.count))
                    counters[header.ifm_index] = InterfaceCounters(name: name, received: header.ifm_data.ifi_ibytes, sent: header.ifm_data.ifi_obytes)
                }
            }

            offset += length
        }

        return counters
    }

    /// The name in the `sockaddr_dl` at `start`, if it lies entirely before `end`.
    private static func name(in bytes: [UInt8], at start: Int, end: Int) -> String? {
        guard start + Self.nameOffset <= end else {
            return nil
        }

        let length = Int(bytes[start + Self.nameLengthOffset])
        guard start + Self.nameOffset + length <= end else {
            return nil
        }

        return String(decoding: bytes[(start + Self.nameOffset) ..< (start + Self.nameOffset + length)], as: UTF8.self)
    }
}
