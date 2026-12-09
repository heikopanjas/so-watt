import SwiftUI
import WattKit

/// One network interface: download and upload over 60 s, each on its own scale and captioned with its peak (`NET-1`).
struct InterfaceRow: View {
    let id: String
    let name: String
    let reports: [Report]
    let timeRange: ClosedRange<Date>

    var body: some View {
        let id = self.id
        return HStack(alignment: .top, spacing: 14) {
            RowLabel(title: self.name, legend: [])
            ThroughputCell(title: "Download", label: String(localized: "\(self.name) download"), reports: self.reports, timeRange: self.timeRange) { report in
                return report.interfaces.first { $0.id == id }?.downloadBytesPerSecond
            }
            ThroughputCell(title: "Upload", label: String(localized: "\(self.name) upload"), reports: self.reports, timeRange: self.timeRange) { report in
                return report.interfaces.first { $0.id == id }?.uploadBytesPerSecond
            }
            EmptyCell()
        }
    }
}
