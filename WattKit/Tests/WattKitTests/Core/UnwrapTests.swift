import Testing

@testable import WattKit

struct UnwrapTests {
    private struct Missing: Error, Equatable {}

    @Test func returnsValue() throws {
        #expect(try unwrap(Optional(3), or: Missing()) == 3)
    }

    @Test func throwsForNil() {
        #expect(throws: Missing()) {
            try unwrap(Int?.none, or: Missing())
        }
    }
}
