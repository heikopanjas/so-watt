// Declarations for the private IOReport library (/usr/lib/libIOReport.dylib).
// The SDK ships libIOReport.tbd but no header. Signatures follow the exports
// used by powermetrics-style tools; Copy/Create results are +1 retained.

#ifndef CIOREPORT_H
#define CIOREPORT_H

#include <CoreFoundation/CoreFoundation.h>
#include <stdint.h>

enum {
    kIOReportFormatSimple = 1,
    kIOReportFormatState = 2,
    kIOReportFormatHistogram = 3,
    kIOReportFormatSimpleArray = 4
};

CFMutableDictionaryRef _Nullable IOReportCopyAllChannels(uint64_t a, uint64_t b) CF_RETURNS_RETAINED;
CFMutableDictionaryRef _Nullable IOReportCopyChannelsInGroup(CFStringRef _Nullable group, CFStringRef _Nullable subgroup, uint64_t a, uint64_t b, uint64_t c) CF_RETURNS_RETAINED;
void IOReportMergeChannels(CFMutableDictionaryRef _Nonnull target, CFMutableDictionaryRef _Nonnull source, CFTypeRef _Nullable unused);

CFTypeRef _Nullable IOReportCreateSubscription(void *_Nullable unused, CFMutableDictionaryRef _Nonnull desiredChannels,
    CFMutableDictionaryRef _Nullable CF_RETURNS_RETAINED *_Nonnull subscribedChannels, uint64_t channelID, CFTypeRef _Nullable options) CF_RETURNS_RETAINED;
CFDictionaryRef _Nullable IOReportCreateSamples(CFTypeRef _Nonnull subscription, CFMutableDictionaryRef _Nonnull subscribedChannels,
    CFTypeRef _Nullable unused) CF_RETURNS_RETAINED;
CFDictionaryRef _Nullable IOReportCreateSamplesDelta(CFDictionaryRef _Nonnull previous, CFDictionaryRef _Nonnull current, CFTypeRef _Nullable unused) CF_RETURNS_RETAINED;

CFStringRef _Nullable IOReportChannelGetGroup(CFDictionaryRef _Nonnull channel) CF_RETURNS_NOT_RETAINED;
CFStringRef _Nullable IOReportChannelGetSubGroup(CFDictionaryRef _Nonnull channel) CF_RETURNS_NOT_RETAINED;
CFStringRef _Nullable IOReportChannelGetChannelName(CFDictionaryRef _Nonnull channel) CF_RETURNS_NOT_RETAINED;
CFStringRef _Nullable IOReportChannelGetUnitLabel(CFDictionaryRef _Nonnull channel) CF_RETURNS_NOT_RETAINED;
int32_t IOReportChannelGetFormat(CFDictionaryRef _Nonnull channel);

int64_t IOReportSimpleGetIntegerValue(CFDictionaryRef _Nonnull channel, int32_t index);

int32_t IOReportStateGetCount(CFDictionaryRef _Nonnull channel);
CFStringRef _Nullable IOReportStateGetNameForIndex(CFDictionaryRef _Nonnull channel, int32_t index) CF_RETURNS_NOT_RETAINED;
int64_t IOReportStateGetResidency(CFDictionaryRef _Nonnull channel, int32_t index);

#endif
