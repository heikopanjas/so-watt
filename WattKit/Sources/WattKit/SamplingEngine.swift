import Foundation

/// Reports of the chosen processors and the system sensors, one per second (`WK-1`). Sampling runs while a consumer
/// iterates, so the app iterates for as long as it runs (`WK-16`); cancelling the iterating task stops it. A processor
/// left out is not subscribed at all, so it costs nothing (`UI-15d`); without any processor the reports carry only the
/// system sensors.
public struct SamplingEngine: AsyncSequence, Sendable {
    public typealias Element = Report

    private let environment: WattKitEnvironment
    private let book: CalibrationBook
    private let processors: [Processor]

    public init(environment: WattKitEnvironment, book: CalibrationBook, processors: [Processor]) {
        self.environment = environment
        self.book = book
        self.processors = processors
    }

    public func makeAsyncIterator() -> Iterator {
        return Iterator(environment: self.environment, book: self.book, processors: self.processors)
    }

    /// Owns the IOReport subscription, which is not `Sendable`, so it stays with the one task that iterates.
    public struct Iterator: AsyncIteratorProtocol {
        /// Samples per report: four 250 ms samples make one 1 s report (`WK-1`, `WK-9`).
        private static let samplesPerReport = 4

        private let environment: WattKitEnvironment
        private let book: CalibrationBook
        private let samplers: [any ProcessorSampler]
        private let system: SystemSampler
        private var poller: ChannelPoller?

        init(environment: WattKitEnvironment, book: CalibrationBook, processors: [Processor]) {
            self.environment = environment
            self.book = book
            self.samplers = processors.map { $0.makeSampler(aneStrategy: .maximum) }
            self.system = SystemSampler(api: environment.makeSystemAPI())
        }

        /// Takes the next four samples and returns their report; never `nil`. Missing counters are unavailable values
        /// (`WK-6`). Throws when IOReport has none of the needed groups, when sampling fails, or when the task is cancelled.
        public mutating func next() async throws -> Report? {
            let measured = try await self.measureProcessors()
            let system = self.system.sample(at: ContinuousClock.now)
            let date = Date()
            return Report(
                timestamp: date,
                processors: await self.book.calibrated(measured, at: date),
                memory: system.memory,
                interfaces: system.interfaces,
                disks: system.disks,
                temperatures: system.temperatures
            )
        }

        /// The chosen processors over one report interval. Without any, it only waits that long, since IOReport has
        /// nothing to subscribe to, so the system sensors still report every second.
        private mutating func measureProcessors() async throws -> [Processor: ProcessorReport] {
            guard self.samplers.isEmpty == false else {
                try await ContinuousClock().sleep(for: self.environment.sampleInterval * Self.samplesPerReport)
                return [:]
            }

            var poller = try self.poller ?? self.makePoller()
            var readings: [Processor: [ProcessorReading]] = [:]
            for _ in 0 ..< Self.samplesPerReport {
                let delta = try await poller.next()
                for sampler in self.samplers {
                    readings[sampler.processor, default: []].append(sampler.reading(from: delta.channels, over: delta.interval))
                }
            }

            self.poller = poller
            return readings.mapValues(ProcessorReport.init(readings:))
        }

        /// Subscribes on the first report rather than at creation, so a missing IOReport group surfaces as a thrown error.
        private func makePoller() throws -> ChannelPoller {
            var seenGroups = Set<String>()
            let groups = self.samplers.flatMap(\.groups).filter { seenGroups.insert($0).inserted }
            let samplers = self.samplers
            let subscription = try IOReportSubscription(groups: groups, api: self.environment.makeIOReportAPI()) { group, subgroup, name in
                return samplers.contains { $0.reads(group: group, subgroup: subgroup, name: name) }
            }
            return try ChannelPoller(subscription: subscription, interval: self.environment.sampleInterval)
        }
    }
}
