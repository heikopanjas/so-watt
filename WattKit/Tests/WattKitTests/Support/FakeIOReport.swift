import CoreFoundation
import Foundation

@testable import WattKit

/// In-memory IOReport. Channels are plain dictionaries; a sample is the subscribed channel list and a delta is the later
/// sample, so every delta reports the channels' configured values.
final class FakeIOReport: IOReportAPI {
    private static let channelsKey = "IOReportChannels"

    /// Channels per group. A group mapped to `[]` exists but is empty; a group not listed doesn't exist (IOReport returns `nil`).
    var groups: [String: [NSDictionary]]
    var failsListing = false
    var failsSubscription = false
    var omitsSubscribedChannels = false
    var failsSampling = false
    var failsDelta = false

    init(groups: [String: [NSDictionary]]) {
        self.groups = groups
    }

    /// Every processor under load, with decoys a sampler must ignore:
    /// - ANE: PMP0 `ANE-FAST-AF-BW` 60 % above its floor, Energy Model `ANE0` 500 mJ.
    /// - CPU: core `ECPU000` 50 % busy, core `PCPU000` 80 % busy (65 % overall); `CPU Energy` 3000 mJ, `EACC_CPU` 1000 mJ,
    ///   `PACC0_CPU` 1500 mJ and `PACC1_CPU` 500 mJ (P 2000 mJ).
    /// - GPU: `GPUPH` 25 % busy, `GPU Energy` 2 J in nJ.
    static func underLoad() -> FakeIOReport {
        return FakeIOReport(groups: [
            "PMP0": [Self.states(group: "PMP0", subgroup: "FAB Floor", name: "ANE-FAST-AF-BW", states: [("VMIN", 40), ("VMAX", 60)])],
            "CPU Stats": [
                Self.states(group: "CPU Stats", subgroup: "CPU Core Performance States", name: "ECPU000", states: [("DOWN", 0), ("IDLE", 50), ("V0P5", 50)]),
                Self.states(group: "CPU Stats", subgroup: "CPU Core Performance States", name: "PCPU000", states: [("DOWN", 10), ("IDLE", 10), ("V0P19", 80)]),
                Self.states(group: "CPU Stats", subgroup: "CPU Core Performance States", name: "SoC", states: [("IDLE", 1), ("V0", 1)]),
                Self.states(group: "CPU Stats", subgroup: "CPU Complex Performance States", name: "ECPU", states: [("IDLE", 100), ("V0P5", 0)])
            ],
            "GPU Stats": [
                Self.states(group: "GPU Stats", subgroup: "GPU Performance States", name: "GPUPH", states: [("OFF", 75), ("P1", 25)]),
                Self.states(group: "GPU Stats", subgroup: "GPU Performance States", name: "GPUPH-OTHER", states: [("OFF", 0), ("P1", 100)]),
                Self.states(group: "GPU Stats", subgroup: "GPU Software Performance States", name: "GPUPH", states: [("OFF", 0), ("P1", 100)])
            ],
            "Energy Model": [
                Self.simple(group: "Energy Model", name: "ANE0", unit: "mJ", value: 500),
                Self.simple(group: "Energy Model", name: "CPU Energy", unit: "mJ", value: 3000),
                Self.simple(group: "Energy Model", name: "EACC_CPU", unit: "mJ", value: 1000),
                Self.simple(group: "Energy Model", name: "EACC_CPU0", unit: "mJ", value: 999),
                Self.simple(group: "Energy Model", name: "PACC0_CPU", unit: "mJ", value: 1500),
                Self.simple(group: "Energy Model", name: "PACC1_CPU", unit: "mJ", value: 500),
                Self.simple(group: "Energy Model", name: "GPU Energy", unit: "nJ", value: 2_000_000_000)
            ]
        ])
    }

    /// One empty channel in each of the named groups, for listing group names.
    static func groups(named names: [String]) -> FakeIOReport {
        return FakeIOReport(groups: Dictionary(uniqueKeysWithValues: names.map { ($0, [["group": $0] as NSDictionary]) }))
    }

    /// The ANE channels only: PMP0 residency without any Energy Model power.
    static func withoutEnergy() -> FakeIOReport {
        return FakeIOReport(groups: ["PMP0": [Self.states(group: "PMP0", subgroup: "FAB Floor", name: "ANE-FAST-AF-BW", states: [("VMIN", 1)])]])
    }

    static func simple(group: String, subgroup: String = "", name: String, unit: String, value: Int64) -> NSDictionary {
        return ["group": group, "subgroup": subgroup, "name": name, "unit": unit, "format": NSNumber(value: 1), "value": NSNumber(value: value)]
    }

    static func states(group: String, subgroup: String, name: String, states: [(String, Int64)]) -> NSDictionary {
        return [
            "group": group, "subgroup": subgroup, "name": name, "unit": "events", "format": NSNumber(value: 2),
            "stateNames": states.map(\.0), "residencies": states.map { NSNumber(value: $0.1) }
        ]
    }

    func copyAllChannels() -> CFMutableDictionary? {
        if self.failsListing == true {
            return nil
        }

        return Self.dictionary(with: self.groups.keys.sorted().flatMap { self.groups[$0] ?? [] })
    }

    func copyChannels(inGroup group: String) -> CFMutableDictionary? {
        guard let channels = self.groups[group] else {
            return nil
        }

        return Self.dictionary(with: channels)
    }

    func mergeChannels(_ source: CFMutableDictionary, into target: CFMutableDictionary) -> Void {
        let target = target as NSMutableDictionary
        target[Self.channelsKey] = Self.channels(in: target) + Self.channels(in: source as NSMutableDictionary)
    }

    func createSubscription(to channels: CFMutableDictionary, subscribedChannels: inout CFMutableDictionary?) -> AnyObject? {
        if self.failsSubscription == true {
            return nil
        }

        subscribedChannels = (self.omitsSubscribedChannels == true) ? nil : channels
        return NSObject()
    }

    func createSamples(subscription: AnyObject, channels: CFMutableDictionary) -> CFDictionary? {
        return (self.failsSampling == true) ? nil : (channels as NSMutableDictionary) as CFDictionary
    }

    func createSamplesDelta(from previous: CFDictionary, to current: CFDictionary) -> CFDictionary? {
        return (self.failsDelta == true) ? nil : current
    }

    func group(of channel: CFDictionary) -> String? {
        return Self.field("group", of: channel) as? String
    }

    func subgroup(of channel: CFDictionary) -> String? {
        return Self.field("subgroup", of: channel) as? String
    }

    func name(of channel: CFDictionary) -> String? {
        return Self.field("name", of: channel) as? String
    }

    func unitLabel(of channel: CFDictionary) -> String? {
        return Self.field("unit", of: channel) as? String
    }

    func format(of channel: CFDictionary) -> Int32 {
        return (Self.field("format", of: channel) as? NSNumber)?.int32Value ?? 0
    }

    func integerValue(of channel: CFDictionary) -> Int64 {
        return (Self.field("value", of: channel) as? NSNumber)?.int64Value ?? 0
    }

    func stateCount(of channel: CFDictionary) -> Int32 {
        return Int32((Self.field("residencies", of: channel) as? [NSNumber])?.count ?? 0)
    }

    func stateName(of channel: CFDictionary, at index: Int32) -> String? {
        return (Self.field("stateNames", of: channel) as? [Any])?[Int(index)] as? String
    }

    func stateResidency(of channel: CFDictionary, at index: Int32) -> Int64 {
        return (Self.field("residencies", of: channel) as? [NSNumber])?[Int(index)].int64Value ?? 0
    }

    /// An empty list becomes a dictionary without the channels key, as IOReport returns for empty groups.
    private static func dictionary(with channels: [NSDictionary]) -> CFMutableDictionary {
        let dictionary = NSMutableDictionary()
        if channels.isEmpty == false {
            dictionary[Self.channelsKey] = channels
        }

        return dictionary as CFMutableDictionary
    }

    private static func channels(in dictionary: NSDictionary) -> [NSDictionary] {
        return dictionary[Self.channelsKey] as? [NSDictionary] ?? []
    }

    private static func field(_ key: String, of channel: CFDictionary) -> Any? {
        return (channel as NSDictionary)[key]
    }
}
