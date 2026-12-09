import CoreML

/// Generates sustained Apple Neural Engine load by running image classification in a loop.
///
/// The classifier's main stage is pinned to the Neural Engine; without that, Vision may pick the GPU or CPU and the ANE stays idle.
public struct ANELoadGenerator: LoadGenerator {
    private let classifier: any ImageClassifier

    /// - Parameter classifier: The classifier to run, normally a ``VisionImageClassifier``.
    public init(classifier: any ImageClassifier) {
        self.classifier = classifier
    }

    /// Runs classification until `duration` has elapsed and returns the number of completed requests.
    /// - Throws: ``ANELoadError/noNeuralEngine`` when the classifier offers no Neural Engine device.
    public func run(for duration: Duration) throws -> Int {
        let devices = try self.classifier.computeStageDevices()[.main] ?? []
        guard let neuralEngine = devices.first(where: Self.isNeuralEngine) else {
            throw ANELoadError.noNeuralEngine
        }

        self.classifier.setMainStageDevice(neuralEngine)

        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: duration)
        var iterations = 0
        repeat {
            try self.classifier.classify()
            iterations += 1
        } while clock.now < deadline

        return iterations
    }

    private static func isNeuralEngine(_ device: MLComputeDevice) -> Bool {
        if case .neuralEngine = device {
            return true
        }

        return false
    }
}
