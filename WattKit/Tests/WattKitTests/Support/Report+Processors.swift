import Foundation

@testable import WattKit

extension Report {
    /// A report with processors only, for tests that are not about the system sensors.
    init(timestamp: Date, processors: [Processor: ProcessorReport]) {
        self.init(timestamp: timestamp, processors: processors, memory: nil, interfaces: [], disks: [], temperatures: [:])
    }
}
