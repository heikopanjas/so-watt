import CoreFoundation
import Foundation

/// A subscription to IOReport channels, producing ``ChannelSample`` values.
///
/// Not `Sendable`: create, sample and release it within one task.
final class IOReportSubscription {
    /// An opaque IOReport sample, only useful as input to ``delta(from:to:)``.
    struct Snapshot {
        fileprivate let dictionary: CFDictionary
    }

    private static let channelsKey = "IOReportChannels"
    private static let formatSimple: Int32 = 1
    private static let formatState: Int32 = 2

    private let api: any IOReportAPI
    private let subscription: AnyObject
    private let subscribedChannels: CFMutableDictionary

    /// Subscribes to the channels in `groups` (all groups when `nil`) that `includes` accepts. Missing groups are skipped.
    ///
    /// Sampling cost grows with every subscribed channel, and a sampler uses a few dozen of the hundreds of channels in
    /// its groups, so the others are left out.
    /// - Throws: ``IOReportError/noChannels(groups:)`` when none of the groups exist on this Mac or `includes` accepts none
    ///   of their channels.
    init(groups: [String]?, api: any IOReportAPI, including includes: (_ group: String, _ subgroup: String, _ name: String) -> Bool) throws {
        guard let desired = Self.copyChannels(groups: groups, api: api) else {
            throw IOReportError.noChannels(groups: groups ?? [])
        }

        let selected = Self.channels(in: desired).filter { channel in
            return includes(api.group(of: channel) ?? "", api.subgroup(of: channel) ?? "", api.name(of: channel) ?? "")
        }
        guard selected.isEmpty == false else {
            throw IOReportError.noChannels(groups: groups ?? [])
        }

        (desired as NSMutableDictionary)[Self.channelsKey] = selected.map { $0 as NSDictionary }
        var subscribed: CFMutableDictionary?
        guard let subscription = api.createSubscription(to: desired, subscribedChannels: &subscribed) else {
            throw IOReportError.subscriptionFailed
        }

        guard let subscribedChannels = subscribed else {
            throw IOReportError.subscriptionFailed
        }

        self.api = api
        self.subscription = subscription
        self.subscribedChannels = subscribedChannels
    }

    /// Takes a sample of all subscribed channels.
    func sample() throws -> Snapshot {
        guard let dictionary = self.api.createSamples(subscription: self.subscription, channels: self.subscribedChannels) else {
            throw IOReportError.samplingFailed
        }

        return Snapshot(dictionary: dictionary)
    }

    /// Returns each channel's change between two samples.
    func delta(from previous: Snapshot, to current: Snapshot) throws -> [ChannelSample] {
        guard let delta = self.api.createSamplesDelta(from: previous.dictionary, to: current.dictionary) else {
            throw IOReportError.samplingFailed
        }

        return Self.channels(in: delta).map(self.channelSample(from:))
    }

    /// The names of all IOReport groups on this Mac, sorted; empty when IOReport lists no channels.
    static func groupNames(api: any IOReportAPI) -> [String] {
        guard let channels = api.copyAllChannels() else {
            return []
        }

        return Set(Self.channels(in: channels).compactMap { api.group(of: $0) }).sorted()
    }

    /// Copies the channel descriptions for `groups`, merged into one dictionary; `nil` when there are none.
    private static func copyChannels(groups: [String]?, api: any IOReportAPI) -> CFMutableDictionary? {
        guard let groups else {
            return Self.nonEmpty(api.copyAllChannels())
        }

        var merged: CFMutableDictionary?
        for group in groups {
            guard let channels = Self.nonEmpty(api.copyChannels(inGroup: group)) else {
                continue
            }

            if let merged {
                api.mergeChannels(channels, into: merged)
            }
            else {
                merged = channels
            }
        }

        return merged
    }

    private static func nonEmpty(_ channels: CFMutableDictionary?) -> CFMutableDictionary? {
        guard let channels else {
            return nil
        }

        if Self.channels(in: channels).isEmpty == true {
            return nil
        }

        return channels
    }

    private static func channels(in dictionary: CFDictionary) -> [CFDictionary] {
        let entries = (dictionary as NSDictionary)[Self.channelsKey] as? [NSDictionary] ?? []
        return entries.map { $0 as CFDictionary }
    }

    private func channelSample(from channel: CFDictionary) -> ChannelSample {
        return ChannelSample(
            group: self.api.group(of: channel) ?? "",
            subgroup: self.api.subgroup(of: channel) ?? "",
            name: self.api.name(of: channel) ?? "",
            unit: self.api.unitLabel(of: channel)?.trimmingCharacters(in: .whitespaces) ?? "",
            value: self.value(of: channel)
        )
    }

    private func value(of channel: CFDictionary) -> ChannelValue {
        let format = self.api.format(of: channel)
        switch format {
            case Self.formatSimple:
                return .simple(self.api.integerValue(of: channel))
            case Self.formatState:
                let states = (0 ..< self.api.stateCount(of: channel)).map { index in
                    return StateResidency(name: self.api.stateName(of: channel, at: index) ?? "", residency: self.api.stateResidency(of: channel, at: index))
                }
                return .states(states)
            default:
                return .unsupported(format: format)
        }
    }
}
