import Testing

@testable import WattKit

struct ThroughputMeterTests {
    private static let start = ContinuousClock.now

    private static func at(_ milliseconds: Int) -> ContinuousClock.Instant {
        return Self.start.advanced(by: .milliseconds(milliseconds))
    }

    private static func counters(_ first: UInt64, _ second: UInt64) -> ThroughputMeter.Counters {
        return ThroughputMeter.Counters(first: first, second: second)
    }

    @Test func firstReadingHasNoRate() {
        var meter = ThroughputMeter()

        #expect(meter.rates(["en0": Self.counters(100, 50)], at: Self.at(0)) == ["en0": ThroughputMeter.Rates(first: nil, second: nil)])
    }

    @Test func rateIsTheChangeOverTheTimeBetweenReadings() {
        var meter = ThroughputMeter()
        _ = meter.rates(["en0": Self.counters(100, 50)], at: Self.at(0))

        #expect(meter.rates(["en0": Self.counters(2100, 1050)], at: Self.at(2000)) == ["en0": ThroughputMeter.Rates(first: 1000, second: 500)])
    }

    @Test func counterGoingBackwardsIsUnavailable() {
        var meter = ThroughputMeter()
        _ = meter.rates(["disk0": Self.counters(100, 50)], at: Self.at(0))

        #expect(meter.rates(["disk0": Self.counters(10, 60)], at: Self.at(1000)) == ["disk0": ThroughputMeter.Rates(first: nil, second: 10)])
    }

    @Test func noTimeBetweenReadingsIsUnavailable() {
        var meter = ThroughputMeter()
        _ = meter.rates(["en0": Self.counters(1, 1)], at: Self.at(0))

        #expect(meter.rates(["en0": Self.counters(3, 3)], at: Self.at(0)) == ["en0": ThroughputMeter.Rates(first: nil, second: nil)])
    }

    @Test func vanishedKeyStartsOverWhenItReturns() {
        var meter = ThroughputMeter()
        _ = meter.rates(["en5": Self.counters(100, 100)], at: Self.at(0))
        _ = meter.rates([:], at: Self.at(1000))

        #expect(meter.rates(["en5": Self.counters(200, 200)], at: Self.at(2000)) == ["en5": ThroughputMeter.Rates(first: nil, second: nil)])
    }
}
