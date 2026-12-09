/// Time a state channel spent in one of its states during a sampling interval.
struct StateResidency: Sendable, Codable, Equatable {
    /// The state name as reported by IOReport, for example `IDLE` or `OFF`.
    let name: String

    /// The residency in the channel's native ticks.
    let residency: Int64
}
