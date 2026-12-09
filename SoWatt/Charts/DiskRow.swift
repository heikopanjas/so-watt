import SwiftUI
import WattKit

/// One physical disk: its main volume's used space, and the disk's reads and writes over 60 s on one scale (`DSK-1`).
struct DiskRow: View {
    let id: String
    let name: String
    let reports: [Report]
    let timeRange: ClosedRange<Date>

    var body: some View {
        let id = self.id
        let read: (Report) -> Double? = { report in
            return report.disks.first { $0.id == id }?.readBytesPerSecond
        }
        let write: (Report) -> Double? = { report in
            return report.disks.first { $0.id == id }?.writeBytesPerSecond
        }
        let latest = self.reports.last?.disks.first { $0.id == id }
        let scale = ThroughputScale.bytesPerSecond(highest: ChartData.maximum(in: self.reports, values: [read, write]))
        let used = ValueFormat.load(latest?.usedPercent)
        let currentRead = ValueFormat.rate(self.reports.last.flatMap(read))
        let currentWrite = ValueFormat.rate(self.reports.last.flatMap(write))
        let rates = [currentRead, currentWrite].joined(separator: " · ")
        let scaleText = String(localized: "of \(ValueFormat.rate(scale))")
        let free = Self.free(on: latest)
        return HStack(alignment: .top, spacing: 14) {
            RowLabel(title: self.name, legend: [.read, .write])

            MetricCell(title: "Space", value: used, detail: free, chart: SpaceBar(usedPercent: latest?.usedPercent))
                .accessibilityLabel(String(localized: "\(self.name) space used"))
                .accessibilityValue([used, free].compactMap { $0 }.joined(separator: ", "))

            MetricCell(
                title: "Read · Write",
                value: rates,
                detail: scaleText,
                chart: MetricGraph(
                    points: ChartData.points(of: .read, in: self.reports, value: read) + ChartData.points(of: .write, in: self.reports, value: write),
                    timeRange: self.timeRange,
                    maximum: scale
                )
            )
            .accessibilityLabel(String(localized: "\(self.name) read and write"))
            .accessibilityValue(String(localized: "Read \(currentRead), write \(currentWrite), \(scaleText)"))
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
