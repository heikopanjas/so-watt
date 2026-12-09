import Testing

@testable import WattKit

struct SMCMessageTests {
    @Test func keyNamesAndCodesRoundTrip() {
        #expect(SMCMessage.keyCountKey == 0x234B_4559)
        #expect(SMCMessage.code(of: "Tp0V") == 0x5470_3056)
        #expect(SMCMessage.name(of: 0x5470_3056) == "Tp0V")
        #expect(SMCKey(code: SMCMessage.code(of: "Tg05"), dataSize: 4).name == "Tg05")
    }

    /// The fields sit where the C structure has them: key 0, data size 28, command 42, index 44, all in host byte order.
    @Test func requestUsesTheStructureLayout() {
        let request = SMCMessage.request(.keyAtIndex, key: 0x0102_0304, dataSize: 4, index: 0x0A0B)

        #expect(request.count == 80)
        #expect(Array(request[0 ..< 4]) == [0x04, 0x03, 0x02, 0x01])
        #expect(Array(request[28 ..< 32]) == [4, 0, 0, 0])
        #expect(request[42] == 8)
        #expect(Array(request[44 ..< 48]) == [0x0B, 0x0A, 0, 0])
        #expect(SMCMessage.request(.readValue, key: 0, dataSize: 0, index: 0)[42] == 5)
        #expect(SMCMessage.request(.keyInfo, key: 0, dataSize: 0, index: 0)[42] == 9)
    }

    @Test func answerReadsTheStructureLayout() throws {
        var bytes = [UInt8](repeating: 0, count: 80)
        bytes.replaceSubrange(0 ..< 4, with: [0x56, 0x30, 0x70, 0x54])
        bytes.replaceSubrange(28 ..< 32, with: [4, 0, 0, 0])
        bytes.replaceSubrange(32 ..< 36, with: [0x20, 0x74, 0x6C, 0x66])
        bytes[40] = 0x84
        bytes.replaceSubrange(48 ..< 52, with: [1, 2, 3, 4])
        let answer = try #require(SMCMessage.answer(from: bytes))

        #expect(answer.key == SMCMessage.code(of: "Tp0V"))
        #expect(answer.dataSize == 4)
        #expect(answer.dataType == SMCMessage.floatType)
        #expect(answer.result == 0x84)
        #expect(answer.bytes.count == 32)
        #expect(Array(answer.bytes.prefix(4)) == [1, 2, 3, 4])
    }

    @Test func shortAnswerIsNoAnswer() {
        #expect(SMCMessage.answer(from: [UInt8](repeating: 0, count: 79)) == nil)
    }

    @Test func decodesValues() {
        #expect(SMCMessage.unsignedValue([0, 0, 0x0B, 0x73]) == 2931)
        #expect(SMCMessage.floatValue(withUnsafeBytes(of: Float(42.5).bitPattern) { Array($0) } + [0, 0]) == 42.5)
    }
}
