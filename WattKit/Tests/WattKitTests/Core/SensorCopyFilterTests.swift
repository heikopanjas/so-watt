import Testing

@testable import WattKit

struct SensorCopyFilterTests {
    private static let keys = ["Tg00", "Tg01", "Tg04"].map { SMCKey(code: SMCMessage.code(of: $0), dataSize: 4) }

    private static func readings(_ values: [String: Double]) -> [UInt32: Double] {
        return Dictionary(uniqueKeysWithValues: values.map { (SMCMessage.code(of: $0.key), $0.value) })
    }

    private static func names(_ codes: Set<UInt32>) -> Set<String> {
        return Set(codes.map(SMCMessage.name(of:)))
    }

    /// `Tg01` reads `Tg00` + 7.5 °C on M3 Max; it counts as a copy once `Tg00` has moved by 1 °C, and only once.
    @Test func findsAKeyThatKeepsItsOffsetWhileItsPredecessorMoves() {
        var filter = SensorCopyFilter(keys: Self.keys)

        #expect(filter.copies(in: Self.readings(["Tg00": 40, "Tg01": 47.5, "Tg04": 40.2])).isEmpty == true)
        #expect(filter.copies(in: Self.readings(["Tg00": 40.9, "Tg01": 48.4, "Tg04": 41.0])).isEmpty == true)
        #expect(Self.names(filter.copies(in: Self.readings(["Tg00": 42, "Tg01": 49.5, "Tg04": 43.1]))) == ["Tg01"])
        #expect(filter.copies(in: Self.readings(["Tg00": 45, "Tg01": 52.5, "Tg04": 46.0])).isEmpty == true)
    }

    /// A key whose offset changed is a sensor of its own and stays one, even if the offset later matches the start again.
    @Test func keepsAKeyWhoseOffsetChanges() {
        var filter = SensorCopyFilter(keys: Self.keys)

        _ = filter.copies(in: Self.readings(["Tg00": 40, "Tg01": 45, "Tg04": 41]))
        #expect(filter.copies(in: Self.readings(["Tg00": 42, "Tg01": 46, "Tg04": 44])).isEmpty == true)
        #expect(filter.copies(in: Self.readings(["Tg00": 44, "Tg01": 49, "Tg04": 45])).isEmpty == true)
    }

    /// A copy of a copy moves exactly as the first, so both are found in the same readings.
    @Test func findsChainedCopiesTogether() {
        var filter = SensorCopyFilter(keys: Self.keys)

        _ = filter.copies(in: Self.readings(["Tg00": 40, "Tg01": 44.9, "Tg04": 44.9]))
        #expect(Self.names(filter.copies(in: Self.readings(["Tg00": 50, "Tg01": 54.9, "Tg04": 54.9]))) == ["Tg01", "Tg04"])
    }

    /// A copy found first is not read again; the key compared with it is then compared with what it copies, from a new start.
    @Test func comparesWithTheSourceOfACopyFoundFirst() {
        var filter = SensorCopyFilter(keys: Self.keys)

        _ = filter.copies(in: Self.readings(["Tg00": 50, "Tg01": 50]))
        _ = filter.copies(in: Self.readings(["Tg00": 50.5, "Tg01": 50.5, "Tg04": 55.4]))
        #expect(Self.names(filter.copies(in: Self.readings(["Tg00": 51.2, "Tg01": 51.2, "Tg04": 56.1]))) == ["Tg01"])
        #expect(filter.copies(in: Self.readings(["Tg00": 52, "Tg04": 56.9])).isEmpty == true)
        #expect(Self.names(filter.copies(in: Self.readings(["Tg00": 53.5, "Tg04": 58.4]))) == ["Tg04"])
    }

    /// A parked P-cluster's keys all read 40 °C; `Tp1h` copies `Tp1g` + 5.1 °C only while they measure. A reading with an
    /// offset of exactly 0 on one side only starts the comparison again instead of deciding it.
    @Test func comparesAgainFromAReadingWhereOnlyOneSideWasParked() {
        let keys = ["Tp1g", "Tp1h"].map { SMCKey(code: SMCMessage.code(of: $0), dataSize: 4) }
        var filter = SensorCopyFilter(keys: keys)

        _ = filter.copies(in: Self.readings(["Tp1g": 40, "Tp1h": 40]))
        #expect(filter.copies(in: Self.readings(["Tp1g": 55, "Tp1h": 60.1])).isEmpty == true)
        #expect(filter.copies(in: Self.readings(["Tp1g": 40, "Tp1h": 40])).isEmpty == true)
        #expect(filter.copies(in: Self.readings(["Tp1g": 58, "Tp1h": 63.1])).isEmpty == true)
        #expect(Self.names(filter.copies(in: Self.readings(["Tp1g": 60, "Tp1h": 65.1]))) == ["Tp1h"])
    }

    /// A key that always reads its predecessor's value is a copy too.
    @Test func findsAnExactDuplicate() {
        var filter = SensorCopyFilter(keys: Self.keys)

        _ = filter.copies(in: Self.readings(["Tg00": 40, "Tg01": 40]))
        #expect(Self.names(filter.copies(in: Self.readings(["Tg00": 42, "Tg01": 42]))) == ["Tg01"])
    }

    /// The start and the decision each need the key and its predecessor in the same readings.
    @Test func waitsForBothKeys() {
        var filter = SensorCopyFilter(keys: Self.keys)

        _ = filter.copies(in: Self.readings(["Tg01": 47.5]))
        _ = filter.copies(in: Self.readings(["Tg00": 40]))
        _ = filter.copies(in: Self.readings(["Tg00": 41, "Tg01": 48.5]))
        #expect(filter.copies(in: Self.readings(["Tg00": 45])).isEmpty == true)
        #expect(Self.names(filter.copies(in: Self.readings(["Tg00": 42, "Tg01": 49.5]))) == ["Tg01"])
    }
}
