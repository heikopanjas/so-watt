/// Calculations shared by the processor samplers.
enum ChannelMath {
    private static let joulesPerUnit: [String: Double] = ["J": 1, "mJ": 1e-3, "uJ": 1e-6, "µJ": 1e-6, "nJ": 1e-9]

    /// Drops repeated channels (same group, subgroup and name) so a channel subscribed twice counts once.
    static func unique(_ channels: [ChannelSample]) -> [ChannelSample] {
        var seen = Set<String>()
        return channels.filter { seen.insert("\($0.group)\u{1F}\($0.subgroup)\u{1F}\($0.name)").inserted }
    }

    /// Total power of the energy `channels` over `interval`; `nil` when none of them carries a known energy unit.
    static func watts(_ channels: [ChannelSample], over interval: Duration) -> Double? {
        let seconds = Double(interval.components.seconds) + Double(interval.components.attoseconds) * 1e-18
        guard seconds > 0 else {
            return nil
        }

        let joules = channels.compactMap(Self.joules(in:))
        if joules.isEmpty == true {
            return nil
        }

        return joules.reduce(0, +) / seconds
    }

    /// Share of a state channel's residency outside the idle states, 0–100; `nil` for channels without residency.
    static func busyPercent(of channel: ChannelSample, isIdle: (_ index: Int, _ name: String) -> Bool) -> Double? {
        guard case .states(let states) = channel.value else {
            return nil
        }

        let total = states.reduce(Int64(0)) { $0 + $1.residency }
        guard total > 0 else {
            return nil
        }

        let idle = states.enumerated().filter { isIdle($0.offset, $0.element.name) }.reduce(Int64(0)) { $0 + $1.element.residency }
        return (1 - Double(idle) / Double(total)) * 100
    }

    /// The arithmetic mean; `nil` for no values.
    static func mean(_ values: [Double]) -> Double? {
        if values.isEmpty == true {
            return nil
        }

        return values.reduce(0, +) / Double(values.count)
    }

    private static func joules(in channel: ChannelSample) -> Double? {
        guard case .simple(let energy) = channel.value else {
            return nil
        }

        guard let scale = Self.joulesPerUnit[channel.unit] else {
            return nil
        }

        return Double(energy) * scale
    }
}
