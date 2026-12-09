import Testing

@testable import WattKit

/// Runs the real CPU and GPU load generators briefly. Needs Metal, which every Apple silicon Mac has; no counters are read.
struct LoadGeneratorTests {
    @Test func cpuLoadCompletesBlocks() throws {
        #expect(try CPULoadGenerator(threadCount: 2).run(for: .milliseconds(5)) >= 2)
    }

    @Test func gpuLoadCompletesDispatches() throws {
        #expect(try GPULoadGenerator().run(for: .milliseconds(5)) > 0)
    }
}
