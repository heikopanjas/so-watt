import CoreFoundation

/// The IOReport functions WattKit uses, so tests can replace IOReport with a fake.
///
/// ``LiveIOReport`` forwards each call to `libIOReport`. Channel dictionaries are opaque: only the same API instance
/// that produced them can read them.
public protocol IOReportAPI {
    /// Descriptions of every channel on this Mac.
    func copyAllChannels() -> CFMutableDictionary?

    /// Descriptions of the channels in `group`.
    func copyChannels(inGroup group: String) -> CFMutableDictionary?

    /// Adds the channels in `source` to `target`.
    func mergeChannels(_ source: CFMutableDictionary, into target: CFMutableDictionary) -> Void

    /// Subscribes to `channels`; `subscribedChannels` receives the channels IOReport accepted.
    func createSubscription(to channels: CFMutableDictionary, subscribedChannels: inout CFMutableDictionary?) -> AnyObject?

    /// Samples every channel in a subscription.
    func createSamples(subscription: AnyObject, channels: CFMutableDictionary) -> CFDictionary?

    /// The change between two samples.
    func createSamplesDelta(from previous: CFDictionary, to current: CFDictionary) -> CFDictionary?

    func group(of channel: CFDictionary) -> String?
    func subgroup(of channel: CFDictionary) -> String?
    func name(of channel: CFDictionary) -> String?
    func unitLabel(of channel: CFDictionary) -> String?

    /// The IOReport format number: 1 simple, 2 state, 3 histogram, 4 simple array.
    func format(of channel: CFDictionary) -> Int32

    func integerValue(of channel: CFDictionary) -> Int64
    func stateCount(of channel: CFDictionary) -> Int32
    func stateName(of channel: CFDictionary, at index: Int32) -> String?
    func stateResidency(of channel: CFDictionary, at index: Int32) -> Int64
}
