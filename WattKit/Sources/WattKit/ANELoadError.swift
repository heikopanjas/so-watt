/// Failures of the ANE load generator.
public enum ANELoadError: Error, Equatable {
    /// The classifier offers no Neural Engine compute device on this Mac.
    case noNeuralEngine
}
