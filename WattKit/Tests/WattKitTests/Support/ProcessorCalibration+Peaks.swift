import Foundation

@testable import WattKit

extension ProcessorCalibration {
    /// A calibration with the given peaks, dated now.
    static func peaks(_ total: Double, clusters: [String: Double] = [:]) -> ProcessorCalibration {
        return ProcessorCalibration(peakPowerWatts: total, clusterPeakPowerWatts: clusters, updatedAt: Date())
    }
}
