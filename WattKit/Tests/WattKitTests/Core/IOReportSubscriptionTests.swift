import Foundation
import Testing

@testable import WattKit

struct IOReportSubscriptionTests {
    @Test func convertsEveryChannelFormat() throws {
        let fake = FakeIOReport(groups: [
            "A": [
                FakeIOReport.simple(group: "A", subgroup: "S", name: "energy", unit: " mJ ", value: 42),
                FakeIOReport.states(group: "A", subgroup: "S", name: "floor", states: [("VMIN", 3), ("VMAX", 1)])
            ],
            "B": [["group": "B", "name": "histogram", "format": 3]]
        ])
        let channels = try Self.delta(groups: ["A", "B"], api: fake)

        #expect(
            channels == [
                ChannelSample(group: "A", subgroup: "S", name: "energy", unit: "mJ", value: .simple(42)),
                ChannelSample(
                    group: "A", subgroup: "S", name: "floor", unit: "events", value: .states([StateResidency(name: "VMIN", residency: 3), StateResidency(name: "VMAX", residency: 1)])),
                ChannelSample(group: "B", subgroup: "", name: "histogram", unit: "", value: .unsupported(format: 3))
            ])
    }

    @Test func missingFieldsBecomeEmptyStrings() throws {
        let fake = FakeIOReport(groups: ["A": [["format": 2, "stateNames": [NSNull()], "residencies": [5]]]])
        let channels = try Self.delta(groups: ["A"], api: fake)

        #expect(channels == [ChannelSample(group: "", subgroup: "", name: "", unit: "", value: .states([StateResidency(name: "", residency: 5)]))])
    }

    @Test func nilGroupsSubscribesToAllChannels() throws {
        let fake = FakeIOReport(groups: ["A": [FakeIOReport.simple(group: "A", name: "x", unit: "mJ", value: 1)], "B": []])

        #expect(try Self.delta(groups: nil, api: fake).map(\.name) == ["x"])
    }

    @Test func missingAndEmptyGroupsAreSkipped() throws {
        let fake = FakeIOReport(groups: ["Empty": [], "A": [FakeIOReport.simple(group: "A", name: "x", unit: "mJ", value: 1)]])

        #expect(try Self.delta(groups: ["Missing", "Empty", "A"], api: fake).map(\.name) == ["x"])
    }

    @Test(arguments: [["Missing"], nil])
    func noChannelsThrows(groups: [String]?) {
        #expect(throws: IOReportError.noChannels(groups: groups ?? [])) {
            try IOReportSubscription(groups: groups, api: FakeIOReport(groups: [:]))
        }
    }

    @Test func refusedSubscriptionThrows() {
        let fake = FakeIOReport.underLoad()
        fake.failsSubscription = true

        #expect(throws: IOReportError.subscriptionFailed) {
            try IOReportSubscription(groups: ["PMP0"], api: fake)
        }
    }

    @Test func missingSubscribedChannelsThrows() {
        let fake = FakeIOReport.underLoad()
        fake.omitsSubscribedChannels = true

        #expect(throws: IOReportError.subscriptionFailed) {
            try IOReportSubscription(groups: ["PMP0"], api: fake)
        }
    }

    @Test func failedSampleThrows() throws {
        let fake = FakeIOReport.underLoad()
        let subscription = try IOReportSubscription(groups: ["PMP0"], api: fake)
        fake.failsSampling = true

        #expect(throws: IOReportError.samplingFailed) {
            try subscription.sample()
        }
    }

    @Test func failedDeltaThrows() throws {
        let fake = FakeIOReport.underLoad()
        let subscription = try IOReportSubscription(groups: ["PMP0"], api: fake)
        let sample = try subscription.sample()
        fake.failsDelta = true

        #expect(throws: IOReportError.samplingFailed) {
            try subscription.delta(from: sample, to: sample)
        }
    }

    @Test func groupNamesAreSortedAndUnique() {
        #expect(IOReportSubscription.groupNames(api: FakeIOReport.underLoad()) == ["CPU Stats", "Energy Model", "GPU Stats", "PMP0"])
    }

    @Test func groupNamesAreEmptyWithoutChannels() {
        let fake = FakeIOReport.underLoad()
        fake.failsListing = true

        #expect(IOReportSubscription.groupNames(api: fake).isEmpty)
    }

    private static func delta(groups: [String]?, api: any IOReportAPI) throws -> [ChannelSample] {
        let subscription = try IOReportSubscription(groups: groups, api: api)
        return try subscription.delta(from: try subscription.sample(), to: try subscription.sample())
    }

    @Test func subscribesOnlyToIncludedChannels() throws {
        let subscription = try IOReportSubscription(groups: ["Energy Model", "PMP0"], api: FakeIOReport.underLoad()) { group, _, name in
            return group == "Energy Model" && name.hasSuffix("_CPU")
        }

        let delta = try subscription.delta(from: try subscription.sample(), to: try subscription.sample())

        #expect(delta.map(\.name) == ["EACC_CPU", "PACC0_CPU", "PACC1_CPU"])
    }

    @Test(arguments: [["PMP0"], nil])
    func nothingIncludedThrows(groups: [String]?) {
        #expect(throws: IOReportError.noChannels(groups: groups ?? [])) {
            try IOReportSubscription(groups: groups, api: FakeIOReport.underLoad()) { _, _, _ in
                return false
            }
        }
    }
}
