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
}
