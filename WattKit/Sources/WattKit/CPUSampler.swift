/// Computes CPU utilization from per-core performance-state residency and CPU power from the Energy Model, in total and
/// per cluster.
///
/// Core channels are named after their cluster (`ECPU000`, `PCPU140` on M3 Max) and spend idle time in `DOWN` or `IDLE`.
/// Cluster energy channels are `EACC_CPU`, `PACC0_CPU`, `PACC1_CPU`; clusters of the same kind are combined, so the
/// result has one `E` and one `P` cluster. `CPU Energy` is the total.
public struct CPUSampler: ProcessorSampler {
    private static let statsGroup = "CPU Stats"
    private static let coreSubgroup = "CPU Core Performance States"
    private static let idleStates: Set<String> = ["DOWN", "IDLE", "OFF"]
    private static let energyGroup = "Energy Model"
    private static let totalEnergyChannel = "CPU Energy"

    // Computed, because Regex is not Sendable and so cannot be a stored static.
    private static var coreClusterPattern: Regex<(Substring, Substring)> {
        return /^([A-Z]+)CPU/
    }

    private static var clusterEnergyPattern: Regex<(Substring, Substring)> {
        return /^([A-Z]+)ACC\d*_CPU$/
    }

    public var processor: Processor {
        return .cpu
    }

    public var groups: [String] {
        return [Self.statsGroup, Self.energyGroup]
    }

    public init() {}

    public func reading(from delta: [ChannelSample], over interval: Duration) -> ProcessorReading {
        let channels = ChannelMath.unique(delta)
        let coreBusy = channels.filter { $0.group == Self.statsGroup && $0.subgroup == Self.coreSubgroup }.compactMap(Self.coreBusyPercent(of:))
        let energy = channels.filter { $0.group == Self.energyGroup }
        let clusterEnergy = Dictionary(grouping: energy.compactMap(Self.clusterEnergy(of:)), by: \.cluster).mapValues { $0.map(\.channel) }
        let clusterBusy = Dictionary(grouping: coreBusy, by: \.cluster).mapValues { $0.map(\.percent) }

        let clusterNames = Set(clusterBusy.keys).union(clusterEnergy.keys)
        let clusters = Dictionary(
            uniqueKeysWithValues: clusterNames.map { name in
                let utilization = ChannelMath.mean(clusterBusy[name] ?? [])
                let power = ChannelMath.watts(clusterEnergy[name] ?? [], over: interval)
                return (name, ProcessorReading(utilizationPercent: utilization, powerWatts: power, clusters: [:]))
            })

        let total = energy.filter { $0.name == Self.totalEnergyChannel }
        return ProcessorReading(utilizationPercent: ChannelMath.mean(coreBusy.map(\.percent)), powerWatts: ChannelMath.watts(total, over: interval), clusters: clusters)
    }

    private static func coreBusyPercent(of channel: ChannelSample) -> (cluster: String, percent: Double)? {
        guard let match = channel.name.firstMatch(of: Self.coreClusterPattern) else {
            return nil
        }

        guard let percent = ChannelMath.busyPercent(of: channel, isIdle: { _, name in Self.idleStates.contains(name) }) else {
            return nil
        }

        return (String(match.1), percent)
    }

    private static func clusterEnergy(of channel: ChannelSample) -> (cluster: String, channel: ChannelSample)? {
        guard let match = channel.name.wholeMatch(of: Self.clusterEnergyPattern) else {
            return nil
        }

        return (String(match.1), channel)
    }
}
