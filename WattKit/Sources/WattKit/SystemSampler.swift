import Foundation

/// Reads memory, network, disks and temperatures once per report (`WK-17`). The interface and disk lists, and the disks' space, are
/// refreshed every ``refreshInterval``; counters are read every time. Nothing here throws: a sensor that cannot be read
/// is unavailable, so it never stops CPU, GPU and ANE sampling.
///
/// Not `Sendable`: it holds I/O Registry handles and stays with the task that iterates the ``SamplingEngine``.
final class SystemSampler {
    static let refreshInterval: Duration = .seconds(5)

    private static let pageSizeName = "hw.pagesize"
    private static let physicalMemoryName = "hw.memsize"
    private static let pressureLevelName = "kern.memorystatus_vm_pressure_level"
    private static let freeLevelName = "kern.memorystatus_level"

    private let api: any SystemAPI
    private var interfaces: [SelectedInterface] = []
    private var disks: [SelectedDisk] = []
    private var refreshedAt: ContinuousClock.Instant?
    private var networkMeter = ThroughputMeter()
    private var diskMeter = ThroughputMeter()
    private let temperatures: TemperatureSampler

    init(api: any SystemAPI) {
        self.api = api
        self.temperatures = TemperatureSampler(api: api)
    }

    deinit {
        for disk in self.disks {
            self.api.ioRelease(disk.driver)
        }
    }

    func sample(at now: ContinuousClock.Instant) -> SystemReading {
        if self.isRefreshDue(at: now) == true {
            self.refresh(at: now)
        }

        return SystemReading(
            memory: self.memory(), interfaces: self.interfaceReports(at: now), disks: self.diskReports(at: now), temperatures: self.temperatures.sample(at: now))
    }

    private func isRefreshDue(at now: ContinuousClock.Instant) -> Bool {
        guard let refreshedAt = self.refreshedAt else {
            return true
        }

        return now - refreshedAt >= Self.refreshInterval
    }

    private func refresh(at now: ContinuousClock.Instant) -> Void {
        self.refreshedAt = now
        self.interfaces = InterfaceSelection.select(ports: self.api.hardwarePorts(), addresses: self.api.interfaceAddresses())
        for disk in self.disks {
            self.api.ioRelease(disk.driver)
        }

        // The mount flags decide which file systems are local disk volumes before any volume is asked for its space, so an
        // unreachable network volume cannot block sampling.
        var located: [(volume: VolumeValues, device: DiskDevice)] = []
        for fileSystem in self.api.mountedFileSystems().filter(DiskSelection.isCandidate) {
            if let device = DiskLocator.device(forVolumeDevice: DiskSelection.bsdName(of: fileSystem), api: self.api) {
                let url = URL(filePath: fileSystem.mountPoint)
                located.append((VolumeValues(url: url, device: fileSystem.device, capacity: self.api.volumeCapacity(of: url)), device))
            }
        }

        let chosen = DiskSelection.chosenIndices(located)
        for index in located.indices where chosen.contains(index) == false {
            self.api.ioRelease(located[index].device.driver)
        }

        self.disks = chosen.map { DiskSelection.disk(volume: located[$0].volume, device: located[$0].device) }
    }

    private func memory() -> MemoryReport? {
        return MemoryUsage.report(
            pages: self.api.virtualMemoryPages(),
            pageSize: self.api.sysctlInteger(Self.pageSizeName),
            physical: self.api.sysctlInteger(Self.physicalMemoryName),
            pressure: self.api.sysctlInteger(Self.pressureLevelName),
            freeLevel: self.api.sysctlInteger(Self.freeLevelName)
        )
    }

    private func interfaceReports(at now: ContinuousClock.Instant) -> [InterfaceReport] {
        // A failed read is left out of the meter, so the next rate spans both seconds and stays right.
        var rates: [String: ThroughputMeter.Rates] = [:]
        if let counters = InterfaceCounterParser.counters(in: self.api.interfaceList()) {
            var keyed: [String: ThroughputMeter.Counters] = [:]
            for interface in self.interfaces {
                if let current = Self.counters(of: interface, in: counters) {
                    keyed[interface.bsdName] = ThroughputMeter.Counters(first: current.received, second: current.sent)
                }
            }

            rates = self.networkMeter.rates(keyed, at: now)
        }

        return self.interfaces.map { interface in
            let rate = rates[interface.bsdName]
            return InterfaceReport(id: interface.bsdName, name: interface.displayName, downloadBytesPerSecond: rate?.first, uploadBytesPerSecond: rate?.second)
        }
    }

    /// The interface's counters, unless its index now belongs to an interface of another name (reused within the refresh
    /// interval).
    private static func counters(of interface: SelectedInterface, in counters: [UInt16: InterfaceCounters]) -> InterfaceCounters? {
        guard let current = counters[interface.index] else {
            return nil
        }

        guard let name = current.name else {
            return current
        }

        guard name == interface.bsdName else {
            return nil
        }

        return current
    }

    private func diskReports(at now: ContinuousClock.Instant) -> [DiskReport] {
        var keyed: [String: ThroughputMeter.Counters] = [:]
        for disk in self.disks {
            if let current = DiskLocator.counters(driver: disk.driver, api: self.api) {
                keyed[disk.id] = current
            }
        }

        let rates = self.diskMeter.rates(keyed, at: now)
        return self.disks.map { disk in
            let rate = rates[disk.id]
            return DiskReport(
                id: disk.id, name: disk.name, usedBytes: disk.usedBytes, totalBytes: disk.totalBytes, readBytesPerSecond: rate?.first, writeBytesPerSecond: rate?.second)
        }
    }
}
