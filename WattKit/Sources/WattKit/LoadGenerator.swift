/// Drives one processor as hard as it can, for calibrating its peak power.
public protocol LoadGenerator {
    /// Runs the load until `duration` has elapsed and returns how many units of work completed.
    func run(for duration: Duration) throws -> Int
}
