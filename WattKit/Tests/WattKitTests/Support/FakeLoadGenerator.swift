@testable import WattKit

/// A load generator that does no work; it either completes one unit or throws.
struct FakeLoadGenerator: LoadGenerator {
    struct Failure: Error, Equatable {}

    let fails: Bool

    func run(for duration: Duration) throws -> Int {
        if self.fails == true {
            throw Failure()
        }

        return 1
    }
}
