import Darwin
import Testing

@testable import WattKit

struct InterfaceCounterParserTests {
    private static func parse(_ bytes: [UInt8], status: Int32 = 0) -> [UInt16: InterfaceCounters]? {
        return InterfaceCounterParser.counters(in: SystemCallResult(status: status, value: bytes))
    }

    @Test func readsInterfaceMessagesWithNamesAndSkipsOthers() {
        let buffer =
            FakeSystem.interfaceMessage(index: 1, received: 10, sent: 20, name: "lo0") + FakeSystem.otherMessage()
            + FakeSystem.interfaceMessage(index: 14, received: 5_000_000_000, sent: 7, name: "en0")

        #expect(
            Self.parse(buffer) == [
                1: InterfaceCounters(name: "lo0", received: 10, sent: 20), 14: InterfaceCounters(name: "en0", received: 5_000_000_000, sent: 7)
            ])
    }

    @Test func messageWithoutLinkAddressHasNoName() {
        #expect(Self.parse(FakeSystem.interfaceMessage(index: 2, received: 1, sent: 1)) == [2: InterfaceCounters(name: nil, received: 1, sent: 1)])
    }

    @Test func nameLongerThanItsMessageIsLeftOut() {
        var message = FakeSystem.interfaceMessage(index: 2, received: 1, sent: 1, name: "en0")
        message[MemoryLayout<if_msghdr2>.size + 5] = 40

        #expect(Self.parse(message) == [2: InterfaceCounters(name: nil, received: 1, sent: 1)])
    }

    @Test func failedCallGivesNoCounters() {
        #expect(Self.parse(FakeSystem.interfaceMessage(index: 1, received: 1, sent: 1), status: -1) == nil)
    }

    @Test func zeroLengthMessageStopsTheWalk() {
        #expect(Self.parse(FakeSystem.otherMessage(length: 0) + FakeSystem.interfaceMessage(index: 1, received: 1, sent: 1)) == [:])
    }

    @Test func truncatedInterfaceMessageIsNotReadPastTheEnd() {
        let truncated = Array(FakeSystem.interfaceMessage(index: 3, received: 1, sent: 1).prefix(40))

        #expect(Self.parse(FakeSystem.interfaceMessage(index: 1, received: 2, sent: 2) + truncated) == [1: InterfaceCounters(name: nil, received: 2, sent: 2)])
    }

    @Test func tooShortForAHeaderGivesNoCounters() {
        #expect(Self.parse([4, 0, 5]) == [:])
    }
}
