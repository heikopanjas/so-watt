import WattKit

/// The interface and disk rows the panel shows, taken from the last successful report, so a sampling outage leaves the
/// rows in place with gaps instead of removing them (`UI-7b`, `UI-9`). With the fixed processor and memory rows they set
/// the panel's height.
struct PanelRows: Equatable {
    static let none = PanelRows(interfaces: [], disks: [])

    let interfaces: [PanelRow]
    let disks: [PanelRow]

    init(interfaces: [PanelRow], disks: [PanelRow]) {
        self.interfaces = interfaces
        self.disks = disks
    }

    init(report: Report) {
        self.interfaces = report.interfaces.map { PanelRow(id: $0.id, name: $0.name) }
        self.disks = report.disks.map { PanelRow(id: $0.id, name: $0.name) }
    }
}
