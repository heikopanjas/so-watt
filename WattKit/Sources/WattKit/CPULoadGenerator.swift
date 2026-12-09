import Dispatch
import Synchronization

/// Drives every CPU core with independent SIMD multiply-add chains.
public struct CPULoadGenerator: LoadGenerator {
    private static let blockSize = 10_000

    private let threadCount: Int

    /// - Parameter threadCount: Threads to run, normally the number of active cores.
    public init(threadCount: Int) {
        self.threadCount = threadCount
    }

    /// Returns the number of completed blocks over all threads.
    public func run(for duration: Duration) throws -> Int {
        let completed = Atomic<Int>(0)
        let deadline = ContinuousClock.now.advanced(by: duration)
        DispatchQueue.concurrentPerform(iterations: self.threadCount) { _ in
            var first = SIMD8<Float>(repeating: 1)
            var second = SIMD8<Float>(repeating: 2)
            var blocks = 0
            repeat {
                for _ in 0 ..< Self.blockSize {
                    first = first * 0.999_999 + 0.000_001
                    second = second * 0.999_999 + 0.000_001
                }
                blocks += 1
            } while ContinuousClock.now < deadline

            // Feeds the results into the count (adds 0, since both stay positive) so the compiler cannot drop the arithmetic.
            completed.add(blocks + Int((first + second).sum().bitPattern >> 31), ordering: .relaxed)
        }

        return completed.load(ordering: .relaxed)
    }
}
