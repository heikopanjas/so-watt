import SwiftUI
import WattKit

/// One network interface: download and upload over 60 s, each on its own scale (`NET-1`).
struct InterfaceRow: View {
    let id: String
    let name: String
    let reports: [Report]
    let timeRange: ClosedRange<Date>

    var body: some View {
        let id = self.id
        let download: (Report) -> Double? = { report in
            return report.interfaces.first { $0.id == id }?.downloadBytesPerSecond
        }
        let upload: (Report) -> Double? = { report in
            return report.interfaces.first { $0.id == id }?.uploadBytesPerSecond
        }
        return HStack(alignment: .top, spacing: 14) {
            RowLabel(title: self.name, legend: [])
            self.cell(title: "Download", label: String(localized: "\(self.name) download"), value: download)
            self.cell(title: "Upload", label: String(localized: "\(self.name) upload"), value: upload)
        }
    }

    private func cell(title: LocalizedStringKey, label: String, value: @escaping (Report) -> Double?) -> some View {
        let scale = ThroughputScale.bytesPerSecond(highest: ChartData.maximum(in: self.reports, values: [value]))
        let current = ValueFormat.rate(self.reports.last.flatMap(value))
        let detail = String(localized: "of \(ValueFormat.rate(scale))")
        return MetricCell(
            title: title,
            value: current,
            detail: detail,
            chart: MetricGraph(points: ChartData.points(of: .total, in: self.reports, value: value), timeRange: self.timeRange, maximum: scale)
        )
        .accessibilityLabel(label)
        .accessibilityValue([current, detail].joined(separator: " "))
    }
}
