/// Computes GPU utilization from the `GPUPH` performance-state residency and GPU power from the Energy Model.
///
/// `GPUPH` starts with an `OFF` state; time in any later state counts as busy. `GPU Energy` is reported in nJ.
public struct GPUSampler: ProcessorSampler {
    private static let statsGroup = "GPU Stats"
    private static let performanceSubgroup = "GPU Performance States"
    private static let performanceChannel = "GPUPH"
    private static let energyGroup = "Energy Model"
    private static let energyChannel = "GPU Energy"

    public var processor: Processor {
        return .gpu
    }

    public var groups: [String] {
        return [Self.statsGroup, Self.energyGroup]
    }

    public init() {}

    public func reading(from delta: [ChannelSample], over interval: Duration) -> ProcessorReading {
        let channels = ChannelMath.unique(delta)
        let performance = channels.filter { $0.group == Self.statsGroup && $0.subgroup == Self.performanceSubgroup && $0.name == Self.performanceChannel }
        let utilization = ChannelMath.mean(
            performance.compactMap { channel in
                return ChannelMath.busyPercent(of: channel) { index, _ in index == 0 }
            })
        let energy = channels.filter { $0.group == Self.energyGroup && $0.name == Self.energyChannel }
        return ProcessorReading(utilizationPercent: utilization, powerWatts: ChannelMath.watts(energy, over: interval), clusters: [:])
    }
}
