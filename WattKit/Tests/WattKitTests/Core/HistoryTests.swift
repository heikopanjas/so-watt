import Foundation
import Testing

@testable import WattKit

struct HistoryTests {
    private static func report(_ second: Int) -> Report {
        return Report(timestamp: Date(timeIntervalSince1970: TimeInterval(second)), processors: [:])
    }

    private static func seconds(of history: History) -> [Int] {
        return history.reports.map { Int($0.timestamp.timeIntervalSince1970) }
    }

    @Test func emptyAtStart() {
        #expect(History().reports.isEmpty)
    }

    @Test func keepsReportsOldestFirstUntilFull() {
        var history = History()
        for second in 1 ... History.capacity {
            history.append(Self.report(second))
        }

        #expect(Self.seconds(of: history) == Array(1 ... 60))
    }

    @Test func dropsOldestOnceFull() {
        var history = History()
        for second in 1 ... History.capacity + 5 {
            history.append(Self.report(second))
        }

        #expect(Self.seconds(of: history) == Array(6 ... 65))
    }

    @Test func keepsUnavailableValues() {
        var history = History()
        let unavailable = ProcessorReport(utilizationPercent: nil, powerWatts: nil, powerPercentOfPeak: nil, clusters: [:])
        history.append(Report(timestamp: Date(), processors: [.gpu: unavailable]))

        #expect(history.reports.first?.gpu?.utilizationPercent == nil)
        #expect(history.reports.first?.gpu != nil)
    }
}
