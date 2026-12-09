import Testing

@testable import WattKit

struct CPUSamplerTests {
    private let sampler = CPUSampler()

    private func reading() throws -> ProcessorReading {
        let api = FakeIOReport.underLoad()
        let subscription = try IOReportSubscription(groups: self.sampler.groups, api: api)
        return self.sampler.reading(from: try subscription.delta(from: try subscription.sample(), to: try subscription.sample()), over: .seconds(1))
    }

    @Test func averagesCoresInTotalAndPerCluster() throws {
        let reading = try self.reading()

        #expect(reading.utilizationPercent == 65)
        #expect(reading.clusters["E"]?.utilizationPercent == 50)
        #expect(reading.clusters["P"]?.utilizationPercent == 80)
    }

    @Test func sumsClusterEnergyPerKind() throws {
        let reading = try self.reading()

        #expect(reading.powerWatts == 3)
        #expect(reading.clusters["E"]?.powerWatts == 1)
        #expect(reading.clusters["P"]?.powerWatts == 2)
        #expect(Set(reading.clusters.keys) == ["E", "P"])
    }

    @Test func clusterWithOnlyEnergyOrOnlyResidency() {
        let channels = [
            ChannelSample(
                group: "CPU Stats", subgroup: "CPU Core Performance States", name: "ECPU000", unit: "",
                value: .states([StateResidency(name: "IDLE", residency: 1), StateResidency(name: "V0", residency: 3)])),
            ChannelSample(group: "CPU Stats", subgroup: "CPU Core Performance States", name: "ECPU010", unit: "", value: .states([StateResidency(name: "IDLE", residency: 0)])),
            ChannelSample(group: "Energy Model", subgroup: "", name: "PACC0_CPU", unit: "mJ", value: .simple(1000))
        ]

        let reading = self.sampler.reading(from: channels, over: .seconds(1))

        #expect(reading.clusters["E"] == ProcessorReading(utilizationPercent: 75, powerWatts: nil, clusters: [:]))
        #expect(reading.clusters["P"] == ProcessorReading(utilizationPercent: nil, powerWatts: 1, clusters: [:]))
        #expect(reading.powerWatts == nil)
    }

    @Test func groupsAreCPUStatsAndEnergyModel() {
        #expect(self.sampler.processor == .cpu)
        #expect(self.sampler.groups == ["CPU Stats", "Energy Model"])
    }
}
