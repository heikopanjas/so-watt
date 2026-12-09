import CoreML

extension MLComputeDevice {
    var isNeuralEngine: Bool {
        if case .neuralEngine = self {
            return true
        }

        return false
    }
}
