/// The top of a power graph's scale (`UI-8`, `UI-17`).
enum PowerScale {
    /// Keeps an idle, uncalibrated processor's scale from collapsing to nothing.
    static let minimumWatts = 1.0

    /// The calibrated peak; before calibration, the highest power seen since launch, at least ``minimumWatts``.
    static func watts(calibratedPeak: Double?, highestSeen: Double) -> Double {
        if let calibratedPeak {
            return calibratedPeak
        }

        return max(highestSeen, Self.minimumWatts)
    }
}
