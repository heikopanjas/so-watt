import Foundation

@testable import WattKit

extension WattKitEnvironment {
    static let fakeChip = "Test Chip"

    /// An environment with fakes, 1 ms sampling and 5 ms calibration per processor. The calibration file defaults to a
    /// fresh path that does not exist yet. `loadRuns` counts how often a load generator is created. A long
    /// `calibrationDuration` keeps a run going while a test acts on it.
    static func fake(
        calibrationURL: URL = .temporaryCalibrationFile(),
        ioReport: @escaping @Sendable () -> any IOReportAPI = { return FakeIOReport.underLoad() },
        loadFails: Bool = false,
        loadRuns: LoadRunCounter = LoadRunCounter(),
        calibrationDuration: Duration = .milliseconds(5),
        system: @escaping @Sendable () -> any SystemAPI = { return FakeSystem.typical() }
    ) -> WattKitEnvironment {
        return WattKitEnvironment(
            makeIOReportAPI: ioReport,
            makeLoadGenerator: { _ in
                loadRuns.increment()
                return FakeLoadGenerator(fails: loadFails)
            },
            makeSystemAPI: system,
            chipName: { return Self.fakeChip },
            calibrationURL: calibrationURL,
            calibrationDuration: calibrationDuration,
            sampleInterval: .milliseconds(1)
        )
    }
}
