/// Requests to and answers from the System Management Controller (`TMP-1`), as the 80-byte `SMCKeyData` structure the
/// `AppleSMC` user client takes with selector 2. Numbers in the structure are in host byte order; the values themselves are
/// in the order their type defines.
enum SMCMessage {
    /// What a request asks for, in the structure's command byte.
    enum Command: UInt8 {
        case readValue = 5
        case keyAtIndex = 8
        case keyInfo = 9
    }

    static let size = 80

    /// The key that holds how many keys the controller has.
    static let keyCountKey = SMCMessage.code(of: "#KEY")

    /// The type of 32-bit floating-point values, which temperatures use.
    static let floatType = SMCMessage.code(of: "flt ")

    private static let keyOffset = 0
    private static let dataSizeOffset = 28
    private static let dataTypeOffset = 32
    private static let resultOffset = 40
    private static let commandOffset = 42
    private static let indexOffset = 44
    private static let bytesOffset = 48
    private static let valueSize = 32

    /// A request for `command`. `key` and `dataSize` name the key to read; `index` is the position for
    /// ``Command/keyAtIndex``.
    static func request(_ command: Command, key: UInt32, dataSize: UInt32, index: UInt32) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: Self.size)
        Self.write(key, into: &bytes, at: Self.keyOffset)
        Self.write(dataSize, into: &bytes, at: Self.dataSizeOffset)
        Self.write(index, into: &bytes, at: Self.indexOffset)
        bytes[Self.commandOffset] = command.rawValue
        return bytes
    }

    /// `nil` when the answer is shorter than the structure.
    static func answer(from bytes: [UInt8]) -> SMCAnswer? {
        guard bytes.count >= Self.size else {
            return nil
        }

        return SMCAnswer(
            key: Self.read(bytes, at: Self.keyOffset),
            dataSize: Self.read(bytes, at: Self.dataSizeOffset),
            dataType: Self.read(bytes, at: Self.dataTypeOffset),
            result: bytes[Self.resultOffset],
            bytes: Array(bytes[Self.bytesOffset ..< Self.bytesOffset + Self.valueSize])
        )
    }

    /// The number in a `ui32` value, which is big-endian.
    static func unsignedValue(_ bytes: [UInt8]) -> UInt32 {
        return bytes.prefix(4).reduce(0) { ($0 << 8) | UInt32($1) }
    }

    /// The number in a `flt ` value, which is in host byte order.
    static func floatValue(_ bytes: [UInt8]) -> Float {
        return Float(bitPattern: Self.read(bytes, at: 0))
    }

    /// The code of a four-character key name such as `Tp0V`.
    static func code(of name: String) -> UInt32 {
        return name.utf8.prefix(4).reduce(0) { ($0 << 8) | UInt32($1) }
    }

    /// The four-character name of a key code.
    static func name(of code: UInt32) -> String {
        let bytes = [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: code >> $0) }
        return String(decoding: bytes, as: UTF8.self)
    }

    private static func write(_ value: UInt32, into bytes: inout [UInt8], at offset: Int) -> Void {
        withUnsafeBytes(of: value) { bytes.replaceSubrange(offset ..< offset + 4, with: $0) }
    }

    private static func read(_ bytes: [UInt8], at offset: Int) -> UInt32 {
        return bytes[offset ..< offset + 4].withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) }
    }
}
