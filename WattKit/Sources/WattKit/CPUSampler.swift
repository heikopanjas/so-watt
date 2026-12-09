/// Computes CPU utilization from per-core performance-state residency and CPU power from the Energy Model, in total and
/// per cluster.
///
/// Core channels are named after their cluster (`ECPU000`, `PCPU140` on M3 Max) and spend idle time in `DOWN` or `IDLE`.
/// Cluster energy channels are `EACC_CPU`, `PACC0_CPU`, `PACC1_CPU`; clusters of the same kind are combined, so the
/// result has one `E` and one `P` cluster. `CPU Energy` is the total.
struct CPUSampler: ProcessorSampler {
    private static let statsGroup = "CPU Stats"
    private static let coreSubgroup = "CPU Core Performance States"
    private static let idleStates: Set<String> = ["DOWN", "IDLE", "OFF"]
    private static let energyGroup = "Energy Model"
    private static let totalEnergyChannel = "CPU Energy"

    private static let coreMarker = "CPU"
    private static let clusterEnergyMarker = "ACC"
    private static let clusterEnergySuffix = "_CPU"

    var processor: Processor {
        return .cpu
    }

    var groups: [String] {
        return [Self.statsGroup, Self.energyGroup]
    }

    init() {}

    /// The per-core performance states, the total CPU energy and the per-cluster energy channels.
    func reads(group: String, subgroup: String, name: String) -> Bool {
        return Self.isCoreChannel(group: group, subgroup: subgroup) || Self.isEnergyChannel(group: group, name: name)
    }

    func reading(from delta: [ChannelSample], over interval: Duration) -> ProcessorReading {
        let channels = ChannelMath.unique(delta)
        let coreBusy = channels.filter { Self.isCoreChannel(group: $0.group, subgroup: $0.subgroup) }.compactMap(Self.coreBusyPercent(of:))
        let energy = channels.filter { Self.isEnergyChannel(group: $0.group, name: $0.name) }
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

    private static func isCoreChannel(group: String, subgroup: String) -> Bool {
        return group == Self.statsGroup && subgroup == Self.coreSubgroup
    }

    private static func isEnergyChannel(group: String, name: String) -> Bool {
        return group == Self.energyGroup && (name == Self.totalEnergyChannel || Self.energyCluster(of: name) != nil)
    }

    private static func coreBusyPercent(of channel: ChannelSample) -> (cluster: String, percent: Double)? {
        guard let cluster = Self.coreCluster(of: channel.name) else {
            return nil
        }

        guard let percent = ChannelMath.busyPercent(of: channel, isIdle: { _, name in Self.idleStates.contains(name) }) else {
            return nil
        }

        return (cluster, percent)
    }

    private static func clusterEnergy(of channel: ChannelSample) -> (cluster: String, channel: ChannelSample)? {
        guard let cluster = Self.energyCluster(of: channel.name) else {
            return nil
        }

        return (cluster, channel)
    }

    // Plain string checks rather than Regex: a Regex cannot be a stored static (it is not Sendable), and building one on
    // every sample was most of the sampler's CPU time.

    /// The cluster of a core channel: the capital letters before `CPU`, so `ECPU000` belongs to `E`.
    private static func coreCluster(of name: String) -> String? {
        guard let marker = name.range(of: Self.coreMarker) else {
            return nil
        }

        return Self.clusterName(name[..<marker.lowerBound])
    }

    /// The cluster of a cluster energy channel: capital letters, `ACC`, optional digits, `_CPU`, so `PACC0_CPU` belongs to `P`.
    private static func energyCluster(of name: String) -> String? {
        guard name.hasSuffix(Self.clusterEnergySuffix) == true else {
            return nil
        }

        var kind = name.dropLast(Self.clusterEnergySuffix.count)
        while kind.last?.isNumber == true {
            kind = kind.dropLast()
        }

        guard kind.hasSuffix(Self.clusterEnergyMarker) == true else {
            return nil
        }

        return Self.clusterName(kind.dropLast(Self.clusterEnergyMarker.count))
    }

    /// `letters` as a cluster name when it is one or more capital ASCII letters.
    private static func clusterName(_ letters: Substring) -> String? {
        guard letters.isEmpty == false else {
            return nil
        }

        guard letters.allSatisfy({ $0.isASCII && $0.isUppercase }) == true else {
            return nil
        }

        return String(letters)
    }
}
