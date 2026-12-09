import Foundation

extension URL {
    /// A calibration file path in a new temporary directory that does not exist yet.
    static func temporaryCalibrationFile() -> URL {
        return FileManager.default.temporaryDirectory.appending(path: "wattkit-tests-\(UUID().uuidString)/calibration.json")
    }

    /// A calibration file path whose parent is a regular file, so saving always fails.
    static func unwritableCalibrationFile() throws -> URL {
        let blocker = FileManager.default.temporaryDirectory.appending(path: "wattkit-tests-\(UUID().uuidString)")
        try Data().write(to: blocker)
        return blocker.appending(path: "calibration.json")
    }
}
