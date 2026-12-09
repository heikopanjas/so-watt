import Foundation

/// Everything measured in one report interval (one second, `WK-1`, `WK-17`). A processor that was not sampled is `nil`;
/// memory is `nil` when it could not be read.
public struct Report: Sendable, Equatable {
    public let timestamp: Date
    public let cpu: ProcessorReport?
    public let gpu: ProcessorReport?
    public let ane: ProcessorReport?

    /// Memory used and pressure (`MEM-1`, `MEM-2`).
    public let memory: MemoryReport?

    /// The active network interfaces, in display order (`NET-1`, `NET-2`).
    public let interfaces: [InterfaceReport]

    /// The physical disks, built-in first (`DSK-1`, `DSK-2`).
    public let disks: [DiskReport]

    public init(timestamp: Date, processors: [Processor: ProcessorReport], memory: MemoryReport?, interfaces: [InterfaceReport], disks: [DiskReport]) {
        self.timestamp = timestamp
        self.cpu = processors[.cpu]
        self.gpu = processors[.gpu]
        self.ane = processors[.ane]
        self.memory = memory
        self.interfaces = interfaces
        self.disks = disks
    }

    /// The sampled processors' reports in display order.
    public var processors: [(processor: Processor, report: ProcessorReport)] {
        let reports = [(Processor.cpu, self.cpu), (Processor.gpu, self.gpu), (Processor.ane, self.ane)]
        return reports.compactMap { processor, report in
            return report.map { (processor, $0) }
        }
    }
}
