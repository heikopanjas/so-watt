import Testing

@testable import WattKit

struct VersionTests {
    @Test func versionIsSemantic() {
        let parts = wattKitVersion.split(separator: ".")
        #expect(parts.count == 3)
        #expect(parts.allSatisfy { Int($0) != nil })
    }
}
