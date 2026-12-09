/// Failures while setting up or reading an IOReport subscription.
enum IOReportError: Error, Equatable {
    /// None of the requested groups has any channels on this Mac.
    case noChannels(groups: [String])

    /// IOReport refused the subscription.
    case subscriptionFailed

    /// IOReport returned no sample.
    case samplingFailed
}
