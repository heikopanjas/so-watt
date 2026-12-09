/// The value an IOReport channel reported for one sampling interval.
public enum ChannelValue: Sendable, Codable, Equatable {
    /// A counter delta, for example energy in the channel's unit.
    case simple(Int64)

    /// Residency per state, in the order IOReport lists the states.
    case states([StateResidency])

    /// A format WattKit does not decode (histograms, arrays), with the raw IOReport format number.
    case unsupported(format: Int32)
}
