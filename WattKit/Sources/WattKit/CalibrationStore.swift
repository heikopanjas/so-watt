import Foundation

/// Reads and writes the per-chip calibration file.
///
/// A missing, unreadable or outdated file counts as empty, so calibration runs again instead of failing.
struct CalibrationStore: Sendable {
    let url: URL

    /// The stored entry for `processor` on `chip`, or `nil` when it has never been calibrated there.
    func calibration(of processor: Processor, on chip: String) -> ProcessorCalibration? {
        return self.load().chips[chip]?[processor]
    }

    /// Stores `calibration` for `processor` on `chip`, keeping all other entries.
    func save(_ calibration: ProcessorCalibration, of processor: Processor, on chip: String) throws -> Void {
        var file = self.load()
        file.chips[chip, default: [:]][processor] = calibration

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        try FileManager.default.createDirectory(at: self.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encoder.encode(file).write(to: self.url, options: .atomic)
    }

    private func load() -> Calibration {
        guard let data = try? Data(contentsOf: self.url) else {
            return Calibration()
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let calibration = try? decoder.decode(Calibration.self, from: data) else {
            return Calibration()
        }

        guard calibration.schemaVersion == Calibration.currentSchemaVersion else {
            return Calibration()
        }

        return calibration
    }
}
