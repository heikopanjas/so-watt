/// Time a state channel spent in one of its states during a sampling interval.
public struct StateResidency: Sendable, Codable, Equatable {
    /// The state name as reported by IOReport, for example `IDLE` or `OFF`.
    public let name: String

    /// The residency in the channel's native ticks.
    public let residency: Int64

    public init(name: String, residency: Int64) {
        self.name = name
        self.residency = residency
    }
}
