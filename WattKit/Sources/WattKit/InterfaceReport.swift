/// One active network interface in one report interval (`NET-1`).
public struct InterfaceReport: Sendable, Equatable, Identifiable {
    /// The BSD name, for example `en0`.
    public let id: String

    /// The name System Settings shows, for example `Wi-Fi`.
    public let name: String

    /// Bytes per second; `nil` when unavailable, for example in the first interval or after a counter reset (`WK-17`).
    public let downloadBytesPerSecond: Double?
    public let uploadBytesPerSecond: Double?

    public init(id: String, name: String, downloadBytesPerSecond: Double?, uploadBytesPerSecond: Double?) {
        self.id = id
        self.name = name
        self.downloadBytesPerSecond = downloadBytesPerSecond
        self.uploadBytesPerSecond = uploadBytesPerSecond
    }
}
