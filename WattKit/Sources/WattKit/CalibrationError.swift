/// Failures of a power calibration.
enum CalibrationError: Error, Equatable {
    /// No positive power was measured under load: the counter is missing or gated on this Mac.
    case powerUnavailable
}
