import Testing

@testable import WattKit

struct ANESamplerTests {
    private static let oneSecond = Duration.seconds(1)

    @Test(arguments: ANEUtilizationStrategy.allCases)
    func idleReadsZero(strategy: ANEUtilizationStrategy) throws {
        let reading = ANESampler(strategy: strategy).reading(from: try Fixture.idle.channels(), over: Self.oneSecond)

        #expect(reading.utilizationPercent == 0)
        #expect(reading.powerWatts == 0)
    }

    @Test(arguments: [ANEUtilizationStrategy.maximum, .afBandwidth])
    func loadReportsBusiestChannel(strategy: ANEUtilizationStrategy) throws {
        let reading = ANESampler(strategy: strategy).reading(from: try Fixture.load.channels(), over: Self.oneSecond)

        let utilization = try #require(reading.utilizationPercent)
        #expect(abs(utilization - 60.2) < 0.1)
    }

    @Test func averageIsBelowMaximumUnderLoad() throws {
        let channels = try Fixture.load.channels()
        let average = try #require(ANESampler(strategy: .average).reading(from: channels, over: Self.oneSecond).utilizationPercent)
        let maximum = try #require(ANESampler(strategy: .maximum).reading(from: channels, over: Self.oneSecond).utilizationPercent)

        #expect(average > 0)
        #expect(average < maximum)
    }

    @Test func powerIsEnergyOverInterval() throws {
        let reading = ANESampler(strategy: .maximum).reading(from: try Fixture.load.channels(), over: .milliseconds(500))

        let power = try #require(reading.powerWatts)
        #expect(abs(power - 3.818) < 0.001)
    }

    @Test func missingChannelsAreUnavailableNotZero() throws {
        let unrelated = try Fixture.load.channels().filter { $0.name.hasPrefix("ANE") == false }
        let reading = ANESampler(strategy: .maximum).reading(from: unrelated, over: Self.oneSecond)

        #expect(reading.utilizationPercent == nil)
        #expect(reading.powerWatts == nil)
    }

    @Test(arguments: ANEUtilizationStrategy.allCases)
    func duplicateChannelsCountOnce(strategy: ANEUtilizationStrategy) throws {
        let channels = try Fixture.load.channels()
        let sampler = ANESampler(strategy: strategy)

        #expect(sampler.reading(from: channels + channels, over: Self.oneSecond) == sampler.reading(from: channels, over: Self.oneSecond))
    }

    @Test(arguments: [("J", 1.0), ("mJ", 1e-3), ("uJ", 1e-6), ("µJ", 1e-6), ("nJ", 1e-9)])
    func energyUnitsScaleToWatts(unit: String, joulesPerUnit: Double) throws {
        let channel = ChannelSample(group: "Energy Model", subgroup: "", name: "ANE0", unit: unit, value: .simple(4000))
        let power = try #require(ANESampler(strategy: .maximum).reading(from: [channel], over: .seconds(2)).powerWatts)

        #expect(abs(power - 2000 * joulesPerUnit) < 1e-12)
    }

    @Test func unknownEnergyUnitIsUnavailable() {
        let channel = ChannelSample(group: "Energy Model", subgroup: "", name: "ANE0", unit: "kWh", value: .simple(1))

        #expect(ANESampler(strategy: .maximum).reading(from: [channel], over: Self.oneSecond).powerWatts == nil)
    }

    @Test func channelWithoutResidencyIsSkipped() {
        let empty = [StateResidency(name: "VMIN", residency: 0), StateResidency(name: "VMAX", residency: 0)]
        let channel = ChannelSample(group: "PMP0", subgroup: "FAB Floor", name: "ANE", unit: "events", value: .states(empty))

        #expect(ANESampler(strategy: .maximum).reading(from: [channel], over: Self.oneSecond).utilizationPercent == nil)
    }
}

extension ANESamplerTests {
    @Test func nonANEChannelsInResidencyGroupsAreIgnored() {
        let channel = ChannelSample(group: "PMP0", subgroup: "FAB Floor", name: "GPU", unit: "events", value: .states([StateResidency(name: "VMIN", residency: 1)]))

        #expect(ANESampler(strategy: .maximum).reading(from: [channel], over: .seconds(1)).utilizationPercent == nil)
    }

    @Test func nonStateChannelHasNoResidency() {
        let channel = ChannelSample(group: "PMP0", subgroup: "", name: "ANE", unit: "events", value: .simple(5))

        #expect(ANESampler(strategy: .maximum).reading(from: [channel], over: .seconds(1)).utilizationPercent == nil)
    }

    @Test func channelWithoutStatesHasNoResidency() {
        let channel = ChannelSample(group: "PMP0", subgroup: "", name: "ANE", unit: "events", value: .states([]))

        #expect(ANESampler(strategy: .maximum).reading(from: [channel], over: .seconds(1)).utilizationPercent == nil)
    }

    @Test func zeroIntervalHasNoPower() throws {
        #expect(ANESampler(strategy: .maximum).reading(from: try Fixture.load.channels(), over: .zero).powerWatts == nil)
    }

    @Test func nonEnergyChannelHasNoPower() {
        let channel = ChannelSample(group: "Energy Model", subgroup: "", name: "ANE0", unit: "mJ", value: .unsupported(format: 3))

        #expect(ANESampler(strategy: .maximum).reading(from: [channel], over: .seconds(1)).powerWatts == nil)
    }

    @Test func groupsIncludeResidencyAndEnergy() {
        #expect(ANESampler(strategy: .maximum).groups == ["PMP", "PMP0", "PMP1", "Energy Model"])
    }

    @Test(arguments: [
        ("PMP0", "FAB Floor", "ANE-FAST-AF-BW", true),
        ("PMP", "", "ANE", true),
        ("Energy Model", "", "ANE0", true),
        ("PMP0", "FAB Floor", "GFX-AF-BW", false),
        ("GPU Stats", "", "ANE0", false)
    ])
    func readsOnlyANEChannels(group: String, subgroup: String, name: String, reads: Bool) {
        #expect(ANESampler(strategy: .maximum).reads(group: group, subgroup: subgroup, name: name) == reads)
    }
}
