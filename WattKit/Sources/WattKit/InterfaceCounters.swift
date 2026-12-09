/// One interface's 64-bit byte counters since it came up.
struct InterfaceCounters: Equatable {
    /// The interface's BSD name from the message's link address, to tell a reused index apart; `nil` when absent.
    let name: String?
    let received: UInt64
    let sent: UInt64
}
