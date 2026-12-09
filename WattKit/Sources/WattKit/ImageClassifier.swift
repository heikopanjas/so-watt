import CoreML
import Vision

/// The Vision calls ``ANELoadGenerator`` uses, so tests can replace Vision with a fake.
public protocol ImageClassifier {
    /// The compute devices Vision offers for each stage of the request.
    func computeStageDevices() throws -> [VNComputeStage: [MLComputeDevice]]

    /// Pins the request's main stage to `device`.
    func setMainStageDevice(_ device: MLComputeDevice) -> Void

    /// Classifies the image once.
    func classify() throws -> Void
}
