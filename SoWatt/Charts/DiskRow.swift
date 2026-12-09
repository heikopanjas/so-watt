import SwiftUI
import WattKit

/// One physical disk over 60 s: its main volume's used space on 0–100 %, and the disk's reads and writes, each on its own
/// scale and captioned with its peak (`DSK-1`).
struct DiskRow: View {
    let id: String
    let name: String
    let reports: [Report]
    let timeRange: ClosedRange<Date>

    var body: some View {
        let id = self.id
        let latest = self.reports.last?.disks.first { $0.id == id }
        let used = ValueFormat.load(latest?.usedPercent)
        let free = Self.free(on: latest)
        return HStack(alignment: .top, spacing: 14) {
            RowLabel(title: self.name, legend: [])

            MetricCell(
                title: "Space",
                value: used,
                detail: free,
                chart: MetricGraph(
                    points: ChartData.points(of: .total, in: self.reports) { report in
                        return report.disks.first { $0.id == id }?.usedPercent
                    },
                    timeRange: self.timeRange,
                    maximum: 100
                )
            )
            .accessibilityLabel(String(localized: "\(self.name) space used"))
            .accessibilityValue([used, free].compactMap { $0 }.joined(separator: ", "))

            ThroughputCell(title: "Read", label: String(localized: "\(self.name) read"), reports: self.reports, timeRange: self.timeRange) { report in
                return report.disks.first { $0.id == id }?.readBytesPerSecond
            }
            ThroughputCell(title: "Write", label: String(localized: "\(self.name) write"), reports: self.reports, timeRange: self.timeRange) { report in
                return report.disks.first { $0.id == id }?.writeBytesPerSecond
            }
        }
    }

    /// `180 GB free`; `nil` when the space is unavailable.
    private static func free(on disk: DiskReport?) -> String? {
        guard let usedBytes = disk?.usedBytes else {
            return nil
        }

        guard let totalBytes = disk?.totalBytes else {
            return nil
        }

        return String(localized: "\(ValueFormat.fileSize(totalBytes - min(usedBytes, totalBytes))) free")
    }
}
