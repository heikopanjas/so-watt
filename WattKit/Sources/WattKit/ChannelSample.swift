/// One IOReport channel's delta over a sampling interval, detached from IOReport.
///
/// Everything past the IOReport boundary works on these values, so the metric logic can be tested
/// against recorded fixtures instead of live hardware.
struct ChannelSample: Sendable, Codable, Equatable {
    let group: String
    let subgroup: String
    let name: String
    let unit: String
    let value: ChannelValue
}
