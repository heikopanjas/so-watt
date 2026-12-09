import Testing

@testable import WattKit

struct GPUSamplerTests {
    private let sampler = GPUSampler()

    @Test func readsPerformanceStatesAndEnergy() throws {
        let api = FakeIOReport.underLoad()
        let subscription = try IOReportSubscription(groups: self.sampler.groups, api: api)
        let delta = try subscription.delta(from: try subscription.sample(), to: try subscription.sample())

        #expect(self.sampler.reading(from: delta, over: .seconds(1)) == ProcessorReading(utilizationPercent: 25, powerWatts: 2, clusters: [:]))
    }

    @Test func missingChannelsAreUnavailable() {
        #expect(self.sampler.reading(from: [], over: .seconds(1)) == .unavailable)
    }

    @Test func groupsAreGPUStatsAndEnergyModel() {
        #expect(self.sampler.processor == .gpu)
        #expect(self.sampler.groups == ["GPU Stats", "Energy Model"])
    }

    @Test(arguments: [
        ("GPU Stats", "GPU Performance States", "GPUPH", true),
        ("GPU Stats", "GPU Software Performance States", "GPUPH", false),
        ("GPU Stats", "GPU Performance States", "GPUPH-OTHER", false),
        ("Energy Model", "", "GPU Energy", true),
        ("Energy Model", "", "CPU Energy", false),
        ("PMP0", "", "GPU Energy", false)
    ])
    func readsOnlyPerformanceStatesAndGPUEnergy(group: String, subgroup: String, name: String, reads: Bool) {
        #expect(self.sampler.reads(group: group, subgroup: subgroup, name: name) == reads)
    }
}
