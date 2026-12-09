/// Memory used and pressure from the raw system values (`MEM-1`, `MEM-2`).
enum MemoryUsage {
    /// `nil` when the page counts, the page size or the physical memory could not be read. Used memory counts app memory
    /// (anonymous minus purgeable), wired and compressed pages, as Activity Monitor's "Memory Used" does.
    static func report(
        pages: SystemCallResult<VirtualMemoryPages>, pageSize: SystemCallResult<Int64>, physical: SystemCallResult<Int64>, pressure: SystemCallResult<Int64>,
        freeLevel: SystemCallResult<Int64>
    )
        -> MemoryReport?
    {
        guard pages.status == 0 else {
            return nil
        }

        guard pageSize.status == 0 else {
            return nil
        }

        guard physical.status == 0 else {
            return nil
        }

        let appPages = pages.value.anonymous - min(pages.value.purgeable, pages.value.anonymous)
        let usedPages = appPages + pages.value.wired + pages.value.compressed
        let used = usedPages * UInt64(max(pageSize.value, 0))
        let total = UInt64(max(physical.value, 0))
        return MemoryReport(usedBytes: min(used, total), totalBytes: total, pressure: Self.pressure(pressure), pressurePercent: Self.pressurePercent(freeLevel))
    }

    /// 100 minus the free percentage, kept within 0–100.
    private static func pressurePercent(_ freeLevel: SystemCallResult<Int64>) -> Double? {
        guard freeLevel.status == 0 else {
            return nil
        }

        return Double(100 - min(max(freeLevel.value, 0), 100))
    }

    private static func pressure(_ result: SystemCallResult<Int64>) -> MemoryPressure? {
        guard result.status == 0 else {
            return nil
        }

        return MemoryPressure(level: result.value)
    }
}
