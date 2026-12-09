import Testing

@testable import WattKit

struct SystemInfoTests {
    @Test func chipNameIsAppleSilicon() {
        #expect(SystemInfo.chipName().hasPrefix("Apple M"))
    }
}
