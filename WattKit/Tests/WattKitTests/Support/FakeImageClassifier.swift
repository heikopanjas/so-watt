import CoreML
import Vision

@testable import WattKit

/// Counts classifications instead of running Vision.
final class FakeImageClassifier: ImageClassifier {
    private let devices: [VNComputeStage: [MLComputeDevice]]
    private(set) var selectedDevice: MLComputeDevice?
    private(set) var classifications = 0

    init(devices: [VNComputeStage: [MLComputeDevice]]) {
        self.devices = devices
    }

    /// Offers this Mac's real devices for the main stage, the Neural Engine last so the search has to skip CPU and GPU.
    static func withAllDevices() -> FakeImageClassifier {
        let devices = MLComputeDevice.allComputeDevices
        return FakeImageClassifier(devices: [.main: devices.filter { $0.isNeuralEngine == false } + devices.filter(\.isNeuralEngine)])
    }

    func computeStageDevices() throws -> [VNComputeStage: [MLComputeDevice]] {
        return self.devices
    }

    func setMainStageDevice(_ device: MLComputeDevice) -> Void {
        self.selectedDevice = device
    }

    func classify() throws -> Void {
        self.classifications += 1
    }
}
