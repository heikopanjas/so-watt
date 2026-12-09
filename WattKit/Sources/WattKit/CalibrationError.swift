/// Failures of a power calibration.
public enum CalibrationError: Error, Equatable {
    /// No positive power was measured under load: the counter is missing or gated on this Mac.
    case powerUnavailable
}
