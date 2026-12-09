import SwiftUI
import WattKit

/// Memory: used and pressure as graphs over 60 s, the pressure with its level (`MEM-1`, `MEM-2`).
struct MemoryRow: View {
    let reports: [Report]
    let timeRange: ClosedRange<Date>

    var body: some View {
        let latest = self.reports.last?.memory
        let used = ValueFormat.load(latest?.usedPercent)
        let amounts = Self.amounts(of: latest)
        let pressure = ValueFormat.load(latest?.pressurePercent)
        return HStack(alignment: .top, spacing: 14) {
            RowLabel(title: String(localized: "Memory"), legend: [])

            MetricCell(
                title: "Used",
                value: used,
                detail: amounts,
                chart: MetricGraph(points: ChartData.points(of: .total, in: self.reports) { $0.memory?.usedPercent }, timeRange: self.timeRange, maximum: 100)
            )
            .accessibilityLabel("Memory used")
            .accessibilityValue([used, amounts].compactMap { $0 }.joined(separator: ", "))

            MetricCell(
                title: "Pressure",
                value: pressure,
                detail: PressureIndicator(pressure: latest?.pressure),
                chart: MetricGraph(points: ChartData.points(of: .total, in: self.reports) { $0.memory?.pressurePercent }, timeRange: self.timeRange, maximum: 100)
            )
            .accessibilityLabel("Memory pressure")
            .accessibilityValue([pressure, PressureStatus.label(for: latest?.pressure)].joined(separator: ", "))

            EmptyCell()
        }
    }

    /// `27.6 GB of 36 GB`; `nil` without a reading.
    private static func amounts(of memory: MemoryReport?) -> String? {
        guard let memory else {
            return nil
        }

        return String(localized: "\(ValueFormat.memory(memory.usedBytes)) of \(ValueFormat.memory(memory.totalBytes))")
    }
}
