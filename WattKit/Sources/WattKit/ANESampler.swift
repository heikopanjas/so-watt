/// Computes ANE utilization from PMP residency and ANE power from the Energy Model.
///
/// Channel layout found on M3 Max, macOS 15 (see `Docs/What High ANE Load Looks Like.md`): the PMP state channels
/// live in group `PMP0`, their first state (`VMIN`) is the idle floor, and `ANE-FAST-AF-BW` leaves the floor under load.
/// Channels are matched by prefix because names differ per chip.
struct ANESampler: ProcessorSampler {
    private static let residencyGroups = ["PMP", "PMP0", "PMP1"]
    private static let energyGroup = "Energy Model"
    private static let channelPrefix = "ANE"
    private static let afBandwidthSuffix = "-AF-BW"

    let strategy: ANEUtilizationStrategy

    var processor: Processor {
        return .ane
    }

    var groups: [String] {
        return Self.residencyGroups + [Self.energyGroup]
    }

    init(strategy: ANEUtilizationStrategy) {
        self.strategy = strategy
    }

    /// The ANE channels in the residency groups and the Energy Model.
    func reads(group: String, subgroup: String, name: String) -> Bool {
        guard name.hasPrefix(Self.channelPrefix) == true else {
            return false
        }

        return Self.residencyGroups.contains(group) || group == Self.energyGroup
    }

    func reading(from delta: [ChannelSample], over interval: Duration) -> ProcessorReading {
        let channels = ChannelMath.unique(delta).filter { $0.name.hasPrefix(Self.channelPrefix) }
        let energy = channels.filter { $0.group == Self.energyGroup }
        return ProcessorReading(utilizationPercent: self.utilizationPercent(from: channels), powerWatts: ChannelMath.watts(energy, over: interval), clusters: [:])
    }

    private func utilizationPercent(from channels: [ChannelSample]) -> Double? {
        let values = channels.filter(self.isResidencyChannel).compactMap { channel in
            return ChannelMath.busyPercent(of: channel) { index, _ in index == 0 }
        }

        switch self.strategy {
            case .maximum:
                return values.max()
            case .afBandwidth:
                return values.max()
            case .average:
                return ChannelMath.mean(values)
        }
    }

    private func isResidencyChannel(_ channel: ChannelSample) -> Bool {
        guard Self.residencyGroups.contains(channel.group) == true else {
            return false
        }

        if self.strategy == .afBandwidth {
            return channel.name.hasSuffix(Self.afBandwidthSuffix)
        }

        return true
    }
}
