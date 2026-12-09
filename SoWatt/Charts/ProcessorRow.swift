import SwiftUI
import WattKit

/// One processor's graphs: load in %, power draw in W and, for the CPU and GPU, the hottest sensor's temperature
/// (`UI-7`, `TMP-1`).
struct ProcessorRow: View {
    /// The top of the temperature graph; Apple silicon throttles at about 105 °C.
    static let maximumCelsius = 110.0

    let processor: Processor
    let reports: [Report]
    let timeRange: ClosedRange<Date>
    let powerScale: Double

    /// Without a calibrated peak the power graph shows plain watts, without a scale to compare against (`UI-17`).
    let isCalibrated: Bool

    var body: some View {
        let series = ChartSeries.all(hasClusters: self.processor == .cpu)
        return HStack(alignment: .top, spacing: 14) {
            RowLabel(title: self.processor.label, legend: series)

            MetricCell(
                title: "Load",
                value: ValueFormat.load(ChartData.latest(of: .load, for: self.processor, in: self.reports)),
                detail: nil,
                chart: MetricGraph(points: ChartData.points(of: .load, for: self.processor, series: series, in: self.reports), timeRange: self.timeRange, maximum: 100)
            )
            .accessibilityLabel("\(self.processor.label) load")
            .accessibilityValue(ValueFormat.load(ChartData.latest(of: .load, for: self.processor, in: self.reports)))

            MetricCell(
                title: "Power",
                value: ValueFormat.power(ChartData.latest(of: .power, for: self.processor, in: self.reports)),
                detail: self.powerScaleText.map { String(localized: "of \($0)") },
                chart: MetricGraph(
                    points: ChartData.points(of: .power, for: self.processor, series: series, in: self.reports), timeRange: self.timeRange, maximum: self.powerScale)
            )
            .accessibilityLabel("\(self.processor.label) power")
            .accessibilityValue(self.powerAccessibilityValue)

            self.temperatureCell
        }
    }

    /// The ANE has no temperature sensors of its own (`TMP-1`).
    @ViewBuilder private var temperatureCell: some View {
        if self.hasTemperature == true {
            let processor = self.processor
            let temperature = ValueFormat.temperature(self.reports.last?.temperatures[processor])
            MetricCell(
                title: "Temperature",
                value: temperature,
                detail: nil,
                chart: MetricGraph(
                    points: ChartData.points(of: .total, in: self.reports) { $0.temperatures[processor] }, timeRange: self.timeRange, maximum: Self.maximumCelsius)
            )
            .accessibilityLabel("\(processor.label) temperature")
            .accessibilityValue(temperature)
        }
        else {
            EmptyCell()
        }
    }

    private var hasTemperature: Bool {
        switch self.processor {
            case .cpu:
                return true
            case .gpu:
                return true
            case .ane:
                return false
        }
    }

    /// The current power and, once calibrated, the scale, for VoiceOver (`UI-8`).
    private var powerAccessibilityValue: String {
        let power = ValueFormat.power(ChartData.latest(of: .power, for: self.processor, in: self.reports))
        guard let scale = self.powerScaleText else {
            return power
        }

        return String(localized: "\(power) of \(scale)")
    }

    private var powerScaleText: String? {
        guard self.isCalibrated == true else {
            return nil
        }

        return ValueFormat.power(self.powerScale)
    }
}
