/// The contents of the calibration file: per chip (keyed by chip name, for example `Apple M3 Max`), one entry per processor.
public struct Calibration: Sendable, Codable, Equatable {
    /// Bumped whenever the file format changes incompatibly; files with another version are ignored, so calibration runs again.
    /// Version 2 added per-processor entries.
    public static let currentSchemaVersion = 2

    public let schemaVersion: Int
    public var chips: [String: [Processor: ProcessorCalibration]]

    /// An empty calibration.
    public init() {
        self.schemaVersion = Self.currentSchemaVersion
        self.chips = [:]
    }
}
