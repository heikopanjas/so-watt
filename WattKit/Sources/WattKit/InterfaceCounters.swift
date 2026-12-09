/// One interface's 64-bit byte counters since it came up.
struct InterfaceCounters: Equatable, Sendable {
    /// The interface's BSD name, to tell a reused index apart.
    let name: String
    let received: UInt64
    let sent: UInt64
}
