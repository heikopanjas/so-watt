/// A network interface SystemConfiguration knows as a hardware port (`NET-2`).
struct HardwarePort {
    let bsdName: String?

    /// The name System Settings shows, for example `Wi-Fi`.
    let displayName: String?

    /// The SystemConfiguration interface type, for example `IEEE80211`, `Ethernet` or `Bridge`.
    let type: String?
}
