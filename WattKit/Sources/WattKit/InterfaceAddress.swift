/// One entry of `getifaddrs`: an interface's name and flags with one of its addresses as raw `sockaddr` bytes.
struct InterfaceAddress {
    let name: String
    let flags: UInt32

    /// The `sockaddr`, `sa_len` bytes long; `nil` when the entry has none.
    let address: [UInt8]?
}
