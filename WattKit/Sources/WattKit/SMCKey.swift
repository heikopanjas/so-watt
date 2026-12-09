/// A System Management Controller key, such as `Tp0V` (`TMP-1`): its four-character code and the size of its value.
struct SMCKey: Sendable, Equatable {
    let code: UInt32
    let dataSize: UInt32

    /// The four characters, such as `Tp0V`.
    var name: String {
        return SMCMessage.name(of: self.code)
    }
}
