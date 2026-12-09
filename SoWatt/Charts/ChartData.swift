import Foundation
import WattKit

/// Turns the history into what one graph draws.
enum ChartData {
    /// Reports come once per second; a longer gap between two of them (sleep, a sampling outage) breaks the line rather
    /// than bridging it with a slope (`UI-9`).
    static let maximumGap: TimeInterval = 1.5

    /// The points of `processor`'s `metric` graph, for each of `series`, oldest first.
    static func points(of metric: Metric, for processor: Processor, series: [ChartSeries], in reports: [Report]) -> [ChartPoint] {
        return series.flatMap { line in
            return Self.segmented(line, reports.map { ($0.timestamp, Self.value(of: metric, for: processor, series: line, in: $0)) })
        }
    }

    /// The newest value of `processor`'s `metric`, or `nil` when there is none or it is unavailable.
    static func latest(of metric: Metric, for processor: Processor, in reports: [Report]) -> Double? {
        guard let report = reports.last else {
            return nil
        }

        return Self.value(of: metric, for: processor, series: .total, in: report)
    }

    /// Splits `values` into segments at each missing value and each gap longer than ``maximumGap``, and drops the missing
    /// values themselves.
    static func segmented(_ series: ChartSeries, _ values: [(date: Date, value: Double?)]) -> [ChartPoint] {
        var segments: [[(date: Date, value: Double)]] = []
        var current: [(date: Date, value: Double)] = []
        for entry in values {
            if let previous = current.last {
                if entry.date.timeIntervalSince(previous.date) > Self.maximumGap {
                    segments.append(current)
                    current = []
                }
            }

            if let value = entry.value {
                current.append((entry.date, value))
                continue
            }

            if current.isEmpty == false {
                segments.append(current)
                current = []
            }
        }

        if current.isEmpty == false {
            segments.append(current)
        }

        return segments.enumerated().flatMap { index, segment in
            return segment.map { ChartPoint(series: series, segment: index, date: $0.date, value: $0.value, isIsolated: segment.count == 1) }
        }
    }

    private static func value(of metric: Metric, for processor: Processor, series: ChartSeries, in report: Report) -> Double? {
        guard let processorReport = Self.processorReport(processor, in: report) else {
            return nil
        }

        guard let clusterName = series.clusterName else {
            return metric.value(in: processorReport)
        }

        guard let cluster = processorReport.clusters[clusterName] else {
            return nil
        }

        return metric.value(in: cluster)
    }

    private static func processorReport(_ processor: Processor, in report: Report) -> ProcessorReport? {
        switch processor {
            case .cpu:
                return report.cpu
            case .gpu:
                return report.gpu
            case .ane:
                return report.ane
        }
    }
}
