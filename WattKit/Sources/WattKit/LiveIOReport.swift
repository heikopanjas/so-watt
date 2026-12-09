import CIOReport
import CoreFoundation

/// ``IOReportAPI`` backed by the private `libIOReport`. Each method forwards one call; all logic lives in ``IOReportSubscription``.
public struct LiveIOReport: IOReportAPI {
    public init() {}

    public func copyAllChannels() -> CFMutableDictionary? {
        return IOReportCopyAllChannels(0, 0)
    }

    public func copyChannels(inGroup group: String) -> CFMutableDictionary? {
        return IOReportCopyChannelsInGroup(group as CFString, nil, 0, 0, 0)
    }

    public func mergeChannels(_ source: CFMutableDictionary, into target: CFMutableDictionary) -> Void {
        IOReportMergeChannels(target, source, nil)
    }

    public func createSubscription(to channels: CFMutableDictionary, subscribedChannels: inout CFMutableDictionary?) -> AnyObject? {
        return IOReportCreateSubscription(nil, channels, &subscribedChannels, 0, nil)
    }

    public func createSamples(subscription: AnyObject, channels: CFMutableDictionary) -> CFDictionary? {
        return IOReportCreateSamples(subscription, channels, nil)
    }

    public func createSamplesDelta(from previous: CFDictionary, to current: CFDictionary) -> CFDictionary? {
        return IOReportCreateSamplesDelta(previous, current, nil)
    }

    public func group(of channel: CFDictionary) -> String? {
        return IOReportChannelGetGroup(channel) as String?
    }

    public func subgroup(of channel: CFDictionary) -> String? {
        return IOReportChannelGetSubGroup(channel) as String?
    }

    public func name(of channel: CFDictionary) -> String? {
        return IOReportChannelGetChannelName(channel) as String?
    }

    public func unitLabel(of channel: CFDictionary) -> String? {
        return IOReportChannelGetUnitLabel(channel) as String?
    }

    public func format(of channel: CFDictionary) -> Int32 {
        return IOReportChannelGetFormat(channel)
    }

    public func integerValue(of channel: CFDictionary) -> Int64 {
        return IOReportSimpleGetIntegerValue(channel, 0)
    }

    public func stateCount(of channel: CFDictionary) -> Int32 {
        return IOReportStateGetCount(channel)
    }

    public func stateName(of channel: CFDictionary, at index: Int32) -> String? {
        return IOReportStateGetNameForIndex(channel, index) as String?
    }

    public func stateResidency(of channel: CFDictionary, at index: Int32) -> Int64 {
        return IOReportStateGetResidency(channel, index)
    }
}
