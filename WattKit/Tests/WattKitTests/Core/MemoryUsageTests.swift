import Testing

@testable import WattKit

struct MemoryUsageTests {
    private static let page = SystemCallResult(status: 0, value: Int64(16384))
    private static let physical = SystemCallResult(status: 0, value: Int64(32 * 1_073_741_824))
    private static let normal = SystemCallResult(status: 0, value: Int64(1))
    private static let free = SystemCallResult(status: 0, value: Int64(91))

    private static func pages(anonymous: UInt64, purgeable: UInt64, wired: UInt64, compressed: UInt64, status: Int32 = 0) -> SystemCallResult<VirtualMemoryPages> {
        return SystemCallResult(status: status, value: VirtualMemoryPages(anonymous: anonymous, purgeable: purgeable, wired: wired, compressed: compressed))
    }

    @Test func usedIsAppWiredAndCompressed() throws {
        let report = try #require(
            MemoryUsage.report(
                pages: Self.pages(anonymous: 1000, purgeable: 100, wired: 200, compressed: 300), pageSize: Self.page, physical: Self.physical, pressure: Self.normal, freeLevel: Self.free)
        )

        #expect(report.usedBytes == 1400 * 16384)
        #expect(report.totalBytes == 32 * 1_073_741_824)
        #expect(report.pressure == .normal)
        #expect(report.pressurePercent == 9)
        #expect(report.usedPercent == Double(1400 * 16384) / Double(32 * 1_073_741_824) * 100)
    }

    @Test func purgeableBeyondAnonymousCountsAsNoAppMemory() throws {
        let report = try #require(
            MemoryUsage.report(
                pages: Self.pages(anonymous: 10, purgeable: 50, wired: 1, compressed: 0), pageSize: Self.page, physical: Self.physical, pressure: Self.normal, freeLevel: Self.free))

        #expect(report.usedBytes == 16384)
    }

    @Test func usedNeverExceedsPhysicalMemory() throws {
        let small = SystemCallResult(status: 0, value: Int64(16384))
        let report = try #require(
            MemoryUsage.report(
                pages: Self.pages(anonymous: 10, purgeable: 0, wired: 10, compressed: 10), pageSize: Self.page, physical: small, pressure: Self.normal, freeLevel: Self.free))

        #expect(report.usedBytes == 16384)
        #expect(report.usedPercent == 100)
    }

    @Test func failedCallsMakeMemoryUnavailable() {
        let pages = Self.pages(anonymous: 1, purgeable: 0, wired: 0, compressed: 0)
        let failed = SystemCallResult(status: -1, value: Int64(0))

        #expect(
            MemoryUsage.report(
                pages: Self.pages(anonymous: 1, purgeable: 0, wired: 0, compressed: 0, status: 5), pageSize: Self.page, physical: Self.physical, pressure: Self.normal,
                freeLevel: Self.free)
                == nil)
        #expect(MemoryUsage.report(pages: pages, pageSize: failed, physical: Self.physical, pressure: Self.normal, freeLevel: Self.free) == nil)
        #expect(MemoryUsage.report(pages: pages, pageSize: Self.page, physical: failed, pressure: Self.normal, freeLevel: Self.free) == nil)
    }

    @Test(arguments: [(Int64(1), MemoryPressure?.some(.normal)), (2, .warning), (4, .critical), (3, nil)])
    func pressureLevels(level: Int64, pressure: MemoryPressure?) throws {
        let pages = Self.pages(anonymous: 1, purgeable: 0, wired: 0, compressed: 0)
        let report = try #require(
            MemoryUsage.report(pages: pages, pageSize: Self.page, physical: Self.physical, pressure: SystemCallResult(status: 0, value: level), freeLevel: Self.free))

        #expect(report.pressure == pressure)
    }

    @Test func unreadablePressureIsUnavailable() throws {
        let pages = Self.pages(anonymous: 1, purgeable: 0, wired: 0, compressed: 0)
        let report = try #require(MemoryUsage.report(pages: pages, pageSize: Self.page, physical: Self.physical, pressure: SystemCallResult(status: -1, value: 1), freeLevel: Self.free))

        #expect(report.pressure == nil)
    }

    @Test(arguments: [(Int64(91), 9.0), (0, 100), (100, 0), (-5, 100), (120, 0)])
    func pressurePercentIsTheShareNotFree(free: Int64, percent: Double) throws {
        let pages = Self.pages(anonymous: 1, purgeable: 0, wired: 0, compressed: 0)
        let report = try #require(
            MemoryUsage.report(pages: pages, pageSize: Self.page, physical: Self.physical, pressure: Self.normal, freeLevel: SystemCallResult(status: 0, value: free)))

        #expect(report.pressurePercent == percent)
    }

    @Test func unreadablePressurePercentIsUnavailable() throws {
        let pages = Self.pages(anonymous: 1, purgeable: 0, wired: 0, compressed: 0)
        let report = try #require(
            MemoryUsage.report(pages: pages, pageSize: Self.page, physical: Self.physical, pressure: Self.normal, freeLevel: SystemCallResult(status: -1, value: 50)))

        #expect(report.pressurePercent == nil)
        #expect(report.pressure == .normal)
    }

    @Test func emptyMemoryReadsZeroPercent() {
        #expect(MemoryReport(usedBytes: 0, totalBytes: 0, pressure: nil, pressurePercent: nil).usedPercent == 0)
    }
}
