import Synchronization

/// Counts load generator runs across tasks.
final class LoadRunCounter: Sendable {
    private let count = Mutex(0)

    var value: Int {
        return self.count.withLock { $0 }
    }

    func increment() -> Void {
        self.count.withLock { $0 += 1 }
    }
}
