/// Failures of the GPU load generator.
public enum GPULoadError: Error, Equatable {
    /// A Metal device, queue, kernel, buffer or command object could not be created.
    case metalUnavailable
}
