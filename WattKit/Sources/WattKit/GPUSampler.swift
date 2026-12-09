/// Computes GPU utilization from the `GPUPH` performance-state residency and GPU power from the Energy Model.
///
/// `GPUPH` starts with an `OFF` state; time in any later state counts as busy. `GPU Energy` is reported in nJ.
struct GPUSampler: ProcessorSampler {
    private static let statsGroup = "GPU Stats"
    private static let performanceSubgroup = "GPU Performance States"
    private static let performanceChannel = "GPUPH"
    private static let energyGroup = "Energy Model"
    private static let energyChannel = "GPU Energy"

    var processor: Processor {
        return .gpu
    }

    var groups: [String] {
        return [Self.statsGroup, Self.energyGroup]
    }

    init() {}

    /// The `GPUPH` performance states and the GPU energy channel.
    func reads(group: String, subgroup: String, name: String) -> Bool {
        return Self.isPerformanceChannel(group: group, subgroup: subgroup, name: name) || Self.isEnergyChannel(group: group, name: name)
    }

    func reading(from delta: [ChannelSample], over interval: Duration) -> ProcessorReading {
        let channels = ChannelMath.unique(delta)
        let performance = channels.filter { Self.isPerformanceChannel(group: $0.group, subgroup: $0.subgroup, name: $0.name) }
        let utilization = ChannelMath.mean(
            performance.compactMap { channel in
                return ChannelMath.busyPercent(of: channel) { index, _ in index == 0 }
            })
        let energy = channels.filter { Self.isEnergyChannel(group: $0.group, name: $0.name) }
        return ProcessorReading(utilizationPercent: utilization, powerWatts: ChannelMath.watts(energy, over: interval), clusters: [:])
    }

    private static func isPerformanceChannel(group: String, subgroup: String, name: String) -> Bool {
        return group == Self.statsGroup && subgroup == Self.performanceSubgroup && name == Self.performanceChannel
    }

    private static func isEnergyChannel(group: String, name: String) -> Bool {
        return group == Self.energyGroup && name == Self.energyChannel
    }
}
