import CIOReport
import CoreFoundation

/// ``IOReportAPI`` backed by the private `libIOReport`. Each method forwards one call; all logic lives in ``IOReportSubscription``.
struct LiveIOReport: IOReportAPI {
    func copyAllChannels() -> CFMutableDictionary? {
        return IOReportCopyAllChannels(0, 0)
    }

    func copyChannels(inGroup group: String) -> CFMutableDictionary? {
        return IOReportCopyChannelsInGroup(group as CFString, nil, 0, 0, 0)
    }

    func mergeChannels(_ source: CFMutableDictionary, into target: CFMutableDictionary) -> Void {
        IOReportMergeChannels(target, source, nil)
    }

    func createSubscription(to channels: CFMutableDictionary, subscribedChannels: inout CFMutableDictionary?) -> AnyObject? {
        return IOReportCreateSubscription(nil, channels, &subscribedChannels, 0, nil)
    }

    func createSamples(subscription: AnyObject, channels: CFMutableDictionary) -> CFDictionary? {
        return IOReportCreateSamples(subscription, channels, nil)
    }

    func createSamplesDelta(from previous: CFDictionary, to current: CFDictionary) -> CFDictionary? {
        return IOReportCreateSamplesDelta(previous, current, nil)
    }

    func group(of channel: CFDictionary) -> String? {
        return IOReportChannelGetGroup(channel) as String?
    }

    func subgroup(of channel: CFDictionary) -> String? {
        return IOReportChannelGetSubGroup(channel) as String?
    }

    func name(of channel: CFDictionary) -> String? {
        return IOReportChannelGetChannelName(channel) as String?
    }

    func unitLabel(of channel: CFDictionary) -> String? {
        return IOReportChannelGetUnitLabel(channel) as String?
    }

    func format(of channel: CFDictionary) -> Int32 {
        return IOReportChannelGetFormat(channel)
    }

    func integerValue(of channel: CFDictionary) -> Int64 {
        return IOReportSimpleGetIntegerValue(channel, 0)
    }

    func stateCount(of channel: CFDictionary) -> Int32 {
        return IOReportStateGetCount(channel)
    }

    func stateName(of channel: CFDictionary, at index: Int32) -> String? {
        return IOReportStateGetNameForIndex(channel, index) as String?
    }

    func stateResidency(of channel: CFDictionary, at index: Int32) -> Int64 {
        return IOReportStateGetResidency(channel, index)
    }
}
