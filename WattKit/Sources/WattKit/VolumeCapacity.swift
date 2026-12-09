/// A volume's name and space as read from its resource values; `nil` where a value was not available.
struct VolumeCapacity {
    let name: String?
    let totalCapacity: Int?

    /// Free space counting purgeable data, as Finder shows it.
    let availableForImportantUsage: Int64?
    let available: Int?
}
