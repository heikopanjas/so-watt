import CoreGraphics
import CoreImage
import CoreML
import Vision

/// ``ImageClassifier`` backed by Vision's built-in image classifier, run on a fixed 512×512 image.
final class VisionImageClassifier: ImageClassifier {
    private static let imageExtent = CGRect(x: 0, y: 0, width: 512, height: 512)

    private let request = VNClassifyImageRequest()
    private let image = CIImage(color: CIColor(red: 0.2, green: 0.5, blue: 0.8)).cropped(to: VisionImageClassifier.imageExtent)

    init() {}

    func computeStageDevices() throws -> [VNComputeStage: [MLComputeDevice]] {
        return try self.request.supportedComputeStageDevices
    }

    func setMainStageDevice(_ device: MLComputeDevice) -> Void {
        self.request.setComputeDevice(device, for: .main)
    }

    func classify() throws -> Void {
        // A new handler per request: a reused handler returns cached results, which keeps the ANE powered but idle (0 W).
        try VNImageRequestHandler(ciImage: self.image, options: [:]).perform([self.request])
    }
}
