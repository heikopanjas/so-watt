/// An active interface chosen for display (`NET-2`).
struct SelectedInterface: Equatable {
    let bsdName: String
    let displayName: String

    /// The interface index, which keys its counters in the `NET_RT_IFLIST2` buffer.
    let index: UInt16
}
