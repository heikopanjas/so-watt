/// How ``ANESampler`` combines the per-channel ANE residency values into one utilization figure.
public enum ANEUtilizationStrategy: String, Sendable, CaseIterable {
    /// The busiest ANE channel. Matches the channel that moves under load without double counting.
    case maximum = "max"

    /// The busiest channel whose name ends in `-AF-BW` (`ANE-FAST-AF-BW` on M3 Max, `ANE-AF-BW` on M1–M4 per the notes).
    case afBandwidth = "af-bw"

    /// The mean of all ANE channels. Channels that never move pull the value down.
    case average
}
