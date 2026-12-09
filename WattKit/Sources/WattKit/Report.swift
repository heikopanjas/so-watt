import Foundation

/// Every sampled processor for one report interval (one second, `WK-1`). A processor that was not sampled is `nil`.
public struct Report: Sendable, Equatable {
    public let timestamp: Date
    public let cpu: ProcessorReport?
    public let gpu: ProcessorReport?
    public let ane: ProcessorReport?

    public init(timestamp: Date, processors: [Processor: ProcessorReport]) {
        self.timestamp = timestamp
        self.cpu = processors[.cpu]
        self.gpu = processors[.gpu]
        self.ane = processors[.ane]
    }

    /// The sampled processors' reports in display order.
    public var processors: [(processor: Processor, report: ProcessorReport)] {
        let reports = [(Processor.cpu, self.cpu), (Processor.gpu, self.gpu), (Processor.ane, self.ane)]
        return reports.compactMap { processor, report in
            return report.map { (processor, $0) }
        }
    }
}
