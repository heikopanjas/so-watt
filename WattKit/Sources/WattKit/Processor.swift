import Foundation

/// A processor WattKit measures.
public enum Processor: String, Sendable, Codable, CodingKeyRepresentable, CaseIterable {
    case cpu
    case gpu
    case ane

    /// The name shown in text output, for example `CPU`.
    public var label: String {
        return self.rawValue.uppercased()
    }

    /// The sampler for this processor. `aneStrategy` only affects the ANE.
    public func makeSampler(aneStrategy: ANEUtilizationStrategy) -> any ProcessorSampler {
        switch self {
            case .cpu:
                return CPUSampler()
            case .gpu:
                return GPUSampler()
            case .ane:
                return ANESampler(strategy: aneStrategy)
        }
    }

    /// The live load generator that drives this processor to its peak power during calibration.
    public func makeLoadGenerator() -> any LoadGenerator {
        switch self {
            case .cpu:
                return CPULoadGenerator(threadCount: ProcessInfo.processInfo.activeProcessorCount)
            case .gpu:
                return GPULoadGenerator()
            case .ane:
                return ANELoadGenerator(classifier: VisionImageClassifier())
        }
    }
}
