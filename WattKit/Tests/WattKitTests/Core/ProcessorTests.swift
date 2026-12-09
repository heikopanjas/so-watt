import Testing

@testable import WattKit

struct ProcessorTests {
    @Test func labelsAreUppercase() {
        #expect(Processor.allCases.map(\.label) == ["CPU", "GPU", "ANE"])
    }

    @Test func samplersMatchTheirProcessor() {
        for processor in Processor.allCases {
            #expect(processor.makeSampler(aneStrategy: .average).processor == processor)
        }
    }

    @Test func liveLoadGeneratorsMatchTheirProcessor() {
        #expect(Processor.cpu.makeLoadGenerator() is CPULoadGenerator)
        #expect(Processor.gpu.makeLoadGenerator() is GPULoadGenerator)
        #expect(Processor.ane.makeLoadGenerator() is ANELoadGenerator)
    }
}
