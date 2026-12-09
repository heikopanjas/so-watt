/// The System Management Controller's answer to one ``SMCMessage`` request.
struct SMCAnswer: Sendable, Equatable {
    /// The key at the requested index (``SMCMessage/Command/keyAtIndex``).
    let key: UInt32

    /// The size and type of the requested key's value (``SMCMessage/Command/keyInfo``).
    let dataSize: UInt32
    let dataType: UInt32

    /// 0 on success; the controller sets it, for example, for a key it does not know.
    let result: UInt8

    /// The value (``SMCMessage/Command/readValue``), 32 bytes, of which ``dataSize`` count.
    let bytes: [UInt8]
}
