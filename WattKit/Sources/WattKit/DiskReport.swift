/// One physical disk in one report interval (`DSK-1`): the space of its main volume and the throughput of the disk.
public struct DiskReport: Sendable, Equatable, Identifiable {
    /// The whole disk's BSD name, for example `disk0`.
    public let id: String

    /// The main volume's name, for example `Macintosh HD`.
    public let name: String

    /// Space of the main volume; `nil` when unavailable.
    public let usedBytes: UInt64?
    public let totalBytes: UInt64?

    /// Bytes per second of the whole disk; `nil` when unavailable (`WK-17`).
    public let readBytesPerSecond: Double?
    public let writeBytesPerSecond: Double?

    public init(id: String, name: String, usedBytes: UInt64?, totalBytes: UInt64?, readBytesPerSecond: Double?, writeBytesPerSecond: Double?) {
        self.id = id
        self.name = name
        self.usedBytes = usedBytes
        self.totalBytes = totalBytes
        self.readBytesPerSecond = readBytesPerSecond
        self.writeBytesPerSecond = writeBytesPerSecond
    }

    /// Space used as a share of the volume, 0–100; `nil` when unavailable.
    public var usedPercent: Double? {
        guard let usedBytes = self.usedBytes else {
            return nil
        }

        guard let totalBytes = self.totalBytes else {
            return nil
        }

        return Double(usedBytes) / Double(max(totalBytes, 1)) * 100
    }
}
