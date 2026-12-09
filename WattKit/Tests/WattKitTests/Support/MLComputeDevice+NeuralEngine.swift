import CoreML

@testable import WattKit

extension MLComputeDevice {
    var isNeuralEngine: Bool {
        if case .neuralEngine = self {
            return true
        }

        return false
    }
}
