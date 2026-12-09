import Foundation

/// Everything WattKit talks to outside the process. The app uses ``live``; tests build one with fakes.
public struct WattKitEnvironment: Sendable {
    /// IOReport, the real load generators, this Mac's chip, So, watt?'s own calibration file (`WK-10a`), 10 s of load per
    /// processor during calibration (`WK-11`) and 250 ms sampling (`WK-7`).
    public static let live = WattKitEnvironment(
        makeIOReportAPI: { return LiveIOReport() },
        makeLoadGenerator: { processor in return processor.makeLoadGenerator() },
        makeSystemAPI: { return LiveSystem() },
        chipName: { return SystemInfo.chipName() },
        calibrationURL: URL.applicationSupportDirectory.appending(path: "SoWatt/calibration.json"),
        calibrationDuration: .seconds(10),
        sampleInterval: .milliseconds(250)
    )

    let makeIOReportAPI: @Sendable () -> any IOReportAPI
    let makeLoadGenerator: @Sendable (Processor) -> any LoadGenerator

    /// Memory, network and disk access for the system sensors (`DS-2`).
    let makeSystemAPI: @Sendable () -> any SystemAPI
    let chipName: @Sendable () -> String

    /// Where the per-chip calibration is stored.
    let calibrationURL: URL

    /// How long calibration loads each processor.
    let calibrationDuration: Duration

    /// Time between two IOReport samples, while monitoring and during calibration.
    let sampleInterval: Duration

    init(
        makeIOReportAPI: @escaping @Sendable () -> any IOReportAPI,
        makeLoadGenerator: @escaping @Sendable (Processor) -> any LoadGenerator,
        makeSystemAPI: @escaping @Sendable () -> any SystemAPI,
        chipName: @escaping @Sendable () -> String,
        calibrationURL: URL,
        calibrationDuration: Duration,
        sampleInterval: Duration
    ) {
        self.makeIOReportAPI = makeIOReportAPI
        self.makeLoadGenerator = makeLoadGenerator
        self.makeSystemAPI = makeSystemAPI
        self.chipName = chipName
        self.calibrationURL = calibrationURL
        self.calibrationDuration = calibrationDuration
        self.sampleInterval = sampleInterval
    }

    /// The calibrator that loads `processor` and samples its power.
    func calibrator(for processor: Processor) -> PowerCalibrator {
        let makeLoadGenerator = self.makeLoadGenerator
        return PowerCalibrator(
            makeIOReportAPI: self.makeIOReportAPI,
            sampler: processor.makeSampler(aneStrategy: .maximum),
            makeLoadGenerator: { return makeLoadGenerator(processor) },
            duration: self.calibrationDuration,
            sampleInterval: self.sampleInterval
        )
    }
}
