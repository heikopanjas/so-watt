import Foundation
import Testing

@testable import WattKit

struct CalibrationStoreTests {
    private let store = CalibrationStore(url: .temporaryCalibrationFile())

    @Test func missingFileHasNoEntry() {
        #expect(self.store.calibration(of: .ane, on: "Apple M3 Max") == nil)
    }

    @Test func storesUnavailablePeakAsNull() throws {
        try self.store.save(.unavailable(at: Date()), of: .ane, on: "Apple M3 Max")

        let entry = try #require(self.store.calibration(of: .ane, on: "Apple M3 Max"))
        #expect(entry.peakPowerWatts == nil)
        #expect(String(decoding: try Data(contentsOf: self.store.url), as: UTF8.self).contains(#""peakPowerWatts" : null"#))
    }

    @Test func storesPeakPerChip() throws {
        try self.store.save(.peaks(2.2), of: .ane, on: "Apple M3 Max")
        try self.store.save(.peaks(23, clusters: ["E": 1.6, "P": 22]), of: .cpu, on: "Apple M3 Max")
        try self.store.save(.peaks(5.1), of: .ane, on: "Apple M1")
        try self.store.save(.peaks(2.4), of: .ane, on: "Apple M3 Max")

        #expect(self.store.calibration(of: .ane, on: "Apple M3 Max")?.peakPowerWatts == 2.4)
        #expect(self.store.calibration(of: .cpu, on: "Apple M3 Max")?.clusterPeakPowerWatts == ["E": 1.6, "P": 22])
        #expect(self.store.calibration(of: .ane, on: "Apple M1")?.peakPowerWatts == 5.1)
        #expect(self.store.calibration(of: .gpu, on: "Apple M3 Max") == nil)
        #expect(self.store.calibration(of: .ane, on: "Apple M4") == nil)
    }

    @Test(arguments: ["not json", #"{"schemaVersion": 1, "chips": {"Apple M1": {"peakPowerWatts": 1, "updatedAt": "2026-12-09T07:00:00Z"}}}"#, #"{"schemaVersion": 99, "chips": {}}"#])
    func unreadableFileCountsAsEmpty(contents: String) throws {
        try FileManager.default.createDirectory(at: self.store.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(contents.utf8).write(to: self.store.url)

        #expect(self.store.calibration(of: .ane, on: "Apple M1") == nil)
    }

    @Test func unwritableLocationThrows() throws {
        let store = CalibrationStore(url: try .unwritableCalibrationFile())

        #expect(throws: (any Error).self) {
            try store.save(.peaks(1), of: .ane, on: "Apple M1")
        }
    }
}
