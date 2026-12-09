/// One IOReport channel's delta over a sampling interval, detached from IOReport.
///
/// Everything past the IOReport boundary works on these values, so the metric logic can be tested
/// against recorded fixtures instead of live hardware.
public struct ChannelSample: Sendable, Codable, Equatable {
    public let group: String
    public let subgroup: String
    public let name: String
    public let unit: String
    public let value: ChannelValue

    public init(group: String, subgroup: String, name: String, unit: String, value: ChannelValue) {
        self.group = group
        self.subgroup = subgroup
        self.name = name
        self.unit = unit
        self.value = value
    }
}
