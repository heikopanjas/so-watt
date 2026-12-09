import Testing

@testable import WattKit

struct MetricValueTests {
    @Test func peakAndAverage() throws {
        let value = try #require(MetricValue(samples: [0, 80, 20, 0]))

        #expect(value == MetricValue(peak: 80, average: 25))
    }

    @Test func unavailableSampleMakesIntervalUnavailable() {
        #expect(MetricValue(samples: [10, nil, 30, 40]) == nil)
    }

    @Test func noSamplesIsUnavailable() {
        #expect(MetricValue(samples: []) == nil)
    }
}
