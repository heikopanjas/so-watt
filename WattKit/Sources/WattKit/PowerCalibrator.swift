import Foundation

/// Measures one processor's peak power by running its load generator while sampling its power, in total and per cluster.
struct PowerCalibrator: Sendable {
    private let makeIOReportAPI: @Sendable () -> any IOReportAPI
    private let sampler: any ProcessorSampler
    private let makeLoadGenerator: @Sendable () -> any LoadGenerator
    private let duration: Duration
    private let sampleInterval: Duration

    /// - Parameters:
    ///   - makeIOReportAPI: Creates the IOReport access used for sampling, inside the sampling task.
    ///   - sampler: Reads the processor's power from each sample.
    ///   - makeLoadGenerator: Creates the load for the processor, inside the load task.
    ///   - duration: How long to run the load.
    ///   - sampleInterval: Time between power samples.
    init(
        makeIOReportAPI: @escaping @Sendable () -> any IOReportAPI,
        sampler: any ProcessorSampler,
        makeLoadGenerator: @escaping @Sendable () -> any LoadGenerator,
        duration: Duration,
        sampleInterval: Duration
    ) {
        self.makeIOReportAPI = makeIOReportAPI
        self.sampler = sampler
        self.makeLoadGenerator = makeLoadGenerator
        self.duration = duration
        self.sampleInterval = sampleInterval
    }

    /// Runs the load and returns the highest power seen, in total and for each cluster that reported power.
    /// - Throws: ``CalibrationError/powerUnavailable`` when no positive total power was measured, or the load generator's error.
    func measure(at date: Date) async throws -> ProcessorCalibration {
        let makeLoadGenerator = self.makeLoadGenerator
        let duration = self.duration
        async let completed = makeLoadGenerator().run(for: duration)

        let subscription = try IOReportSubscription(groups: self.sampler.groups, api: self.makeIOReportAPI(), including: self.sampler.reads(group:subgroup:name:))
        var poller = try ChannelPoller(subscription: subscription, interval: self.sampleInterval)
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: duration)
        var peak = 0.0
        var clusterPeaks: [String: Double] = [:]
        repeat {
            let delta = try await poller.next()
            let reading = self.sampler.reading(from: delta.channels, over: delta.interval)
            peak = max(peak, reading.powerWatts ?? 0)
            for (name, cluster) in reading.clusters {
                clusterPeaks[name] = max(clusterPeaks[name, default: 0], cluster.powerWatts ?? 0)
            }
        } while clock.now < deadline

        _ = try await completed
        guard peak > 0 else {
            throw CalibrationError.powerUnavailable
        }

        return ProcessorCalibration(peakPowerWatts: peak, clusterPeakPowerWatts: clusterPeaks.filter { $0.value > 0 }, updatedAt: date)
    }
}
