/// The last 60 reports, one per second (`UI-7a`). Appending is O(1); the oldest report drops out once it is full.
public struct History: Sendable {
    /// Reports kept: 60 seconds at one report per second.
    public static let capacity = 60

    private var storage: [Report] = []

    /// Where the next report goes once the storage is full; it holds the oldest report then.
    private var nextIndex = 0

    public init() {
        self.storage.reserveCapacity(Self.capacity)
    }

    public mutating func append(_ report: Report) -> Void {
        if self.storage.count < Self.capacity {
            self.storage.append(report)
            return
        }

        self.storage[self.nextIndex] = report
        self.nextIndex = (self.nextIndex + 1) % Self.capacity
    }

    /// The kept reports, oldest first.
    public var reports: [Report] {
        return Array(self.storage[self.nextIndex...] + self.storage[..<self.nextIndex])
    }
}
