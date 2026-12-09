/// The hottest temperature of the CPU and of the GPU, from the System Management Controller (`TMP-1`–`TMP-4`).
///
/// Each SMC read takes about 0.25 ms and the CPU has about 100 sensors, so reading all of them every second would cost more
/// than all other sampling together. Every ``rescanInterval`` it reads all of them and remembers the ``keysPerProcessor``
/// hottest; in between it reads only those. The GPU's sensors are all read every second (``readsEverySensor``). Keys that
/// only copy another key are dropped (``SensorCopyFilter``). While a processor's own sensors have no reading, its
/// ``fallbackKeys`` stand in. Nothing here throws: without the SMC or its sensors there are no temperatures.
///
/// Not `Sendable`: it holds the SMC connection and stays with the task that iterates the ``SamplingEngine``.
final class TemperatureSampler {
    static let rescanInterval: Duration = .seconds(30)
    static let keysPerProcessor = 4

    /// Processors whose sensors are all read every second. Which GPU sensor is hottest changes with the load within seconds,
    /// so a few chosen at a rescan step at the next one; the GPU has few sensors once copies are dropped (16 on M3 Max).
    static let readsEverySensor: Set<Processor> = [.gpu]

    /// The key name prefixes of each processor's sensors, as Apple silicon names them: `Tp` and `Te` on the CPU's cores,
    /// `Tg` on the GPU.
    static let families: [Processor: [String]] = [.cpu: ["Tp", "Te"], .gpu: ["Tg"]]

    /// Keys that keep measuring next to a processor whose own sensors are off (`TMP-4`). The GPU powers down at idle and its
    /// `Tg` keys then read 0; the die sensors around it read within about 1 °C of them meanwhile. On M3 Max; on a chip
    /// without these keys the GPU has no temperature while it is off.
    static let fallbackKeys: [Processor: [String]] = [.gpu: ["Tf14", "Tf18", "Tf19", "Tf1A", "Tf24", "Tf28", "Tf29", "Tf2A"]]

    /// Readings outside this range are not temperatures (unused sensors read 0 or garbage).
    static let plausible: ClosedRange<Float> = 1 ... 150

    /// A fall this large within one sample is not cooling (at most about 6 °C/s measured) but kept keys that stopped
    /// measuring: a parked P-cluster's keys read 40 °C, and nothing for a moment. The keys are chosen again at once.
    static let suddenFall = 8.0

    private let api: any SystemAPI
    private var connection: UInt32?

    /// Every sensor of each processor, listed when the SMC is opened.
    private var sensors: [Processor: [SMCKey]] = [:]
    private var hottest: [Processor: [SMCKey]] = [:]
    private var fallbacks: [Processor: [SMCKey]] = [:]
    private var copies = SensorCopyFilter(keys: [])
    private var rescannedAt: ContinuousClock.Instant?
    private var latest: [Processor: Double] = [:]

    init(api: any SystemAPI) {
        self.api = api
    }

    deinit {
        if let connection = self.connection {
            self.api.smcClose(connection)
        }
    }

    /// The hottest reading of each processor with sensors, in °C.
    func sample(at now: ContinuousClock.Instant) -> [Processor: Double] {
        if self.isRescanDue(at: now) == true {
            return self.rescan(at: now)
        }

        guard let connection = self.connection else {
            return [:]
        }

        let temperatures = self.read(self.hottest, connection: connection, isRescan: false)
        if self.hasStopped(temperatures) == true {
            return self.rescan(at: now)
        }

        self.latest = temperatures
        return temperatures
    }

    /// `true` when a processor's reading vanished or fell by ``suddenFall`` or more since the last sample. Processors whose
    /// sensors are all read gain nothing from a rescan.
    private func hasStopped(_ temperatures: [Processor: Double]) -> Bool {
        return self.latest.contains { processor, latest in
            guard Self.readsEverySensor.contains(processor) == false else {
                return false
            }

            guard let current = temperatures[processor] else {
                return true
            }

            return latest - current >= Self.suddenFall
        }
    }

    private func isRescanDue(at now: ContinuousClock.Instant) -> Bool {
        guard let rescannedAt = self.rescannedAt else {
            return true
        }

        return now - rescannedAt >= Self.rescanInterval
    }

    /// Reads every sensor and keeps the hottest of each processor for the next seconds.
    private func rescan(at now: ContinuousClock.Instant) -> [Processor: Double] {
        self.rescannedAt = now
        self.latest = self.discoveredSensors().map { self.read($0.sensors, connection: $0.connection, isRescan: true) } ?? [:]
        return self.latest
    }

    /// The hottest reading of each processor that is not a copy. Copies found are not read again; a rescan also chooses the
    /// keys read until the next one.
    private func read(_ keys: [Processor: [SMCKey]], connection: UInt32, isRescan: Bool) -> [Processor: Double] {
        let readings = keys.mapValues { keys in
            return keys.compactMap { key in
                return self.temperature(of: key, connection: connection).map { (key: key, value: $0) }
            }
        }
        let copies = self.copies.copies(in: Dictionary(uniqueKeysWithValues: readings.values.joined().map { ($0.key.code, $0.value) }))
        if copies.isEmpty == false {
            self.sensors = self.sensors.mapValues { $0.filter { copies.contains($0.code) == false } }
            self.hottest = self.hottest.mapValues { $0.filter { copies.contains($0.code) == false } }
        }

        var temperatures: [Processor: Double] = [:]
        for (processor, readings) in readings {
            let sensors = readings.filter { copies.contains($0.key.code) == false }
            if isRescan == true {
                // Every sensor, also those without a reading now, so one that reads again counts at once.
                if Self.readsEverySensor.contains(processor) == true {
                    self.hottest[processor] = self.sensors[processor]
                }
                else {
                    self.hottest[processor] = Array(sensors.sorted { $0.value > $1.value }.prefix(Self.keysPerProcessor).map(\.key))
                }
            }

            temperatures[processor] = sensors.map(\.value).max() ?? self.fallbackTemperature(of: processor, connection: connection)
        }

        return temperatures
    }

    /// The hottest fallback key of a processor whose own sensors have no reading (`TMP-4`).
    private func fallbackTemperature(of processor: Processor, connection: UInt32) -> Double? {
        return self.fallbacks[processor]?.compactMap { self.temperature(of: $0, connection: connection) }.max()
    }

    /// Opens the SMC and lists the sensors once; a failed open is tried again at the next rescan.
    private func discoveredSensors() -> (connection: UInt32, sensors: [Processor: [SMCKey]])? {
        if let connection = self.connection {
            return (connection, self.sensors)
        }

        let opened = self.api.smcOpen()
        guard opened.status == 0 else {
            return nil
        }

        self.connection = opened.value
        let listed = self.listSensors(connection: opened.value)
        self.sensors = listed.sensors
        self.fallbacks = listed.fallbacks
        // Each processor's keys in the SMC's order, which lists each copy right after the key it copies.
        self.copies = SensorCopyFilter(keys: Processor.allCases.flatMap { self.sensors[$0] ?? [] })
        return (opened.value, self.sensors)
    }

    /// Every floating-point key of each processor's families, and its fallback keys.
    private func listSensors(connection: UInt32) -> (sensors: [Processor: [SMCKey]], fallbacks: [Processor: [SMCKey]]) {
        var sensors: [Processor: [SMCKey]] = [:]
        var fallbacks: [Processor: [SMCKey]] = [:]
        guard let count = self.keyCount(connection: connection) else {
            return (sensors, fallbacks)
        }

        for index in 0 ..< count {
            if let key = self.key(at: index, connection: connection) {
                let name = SMCMessage.name(of: key)
                if let processor = Self.processor(forKeyNamed: name) {
                    if let sensor = self.temperatureKey(key, connection: connection) {
                        sensors[processor, default: []].append(sensor)
                    }
                }

                if let processor = Self.fallbackProcessor(forKeyNamed: name) {
                    if let sensor = self.temperatureKey(key, connection: connection) {
                        fallbacks[processor, default: []].append(sensor)
                    }
                }
            }
        }

        return (sensors, fallbacks)
    }

    /// The key, when it holds a 32-bit floating-point value as temperatures do.
    private func temperatureKey(_ key: UInt32, connection: UInt32) -> SMCKey? {
        guard let info = self.call(connection, SMCMessage.request(.keyInfo, key: key, dataSize: 0, index: 0)) else {
            return nil
        }

        guard info.dataType == SMCMessage.floatType else {
            return nil
        }

        guard info.dataSize == 4 else {
            return nil
        }

        return SMCKey(code: key, dataSize: info.dataSize)
    }

    static func processor(forKeyNamed name: String) -> Processor? {
        return Self.families.first { _, prefixes in
            return prefixes.contains { name.hasPrefix($0) }
        }?.key
    }

    static func fallbackProcessor(forKeyNamed name: String) -> Processor? {
        return Self.fallbackKeys.first { $0.value.contains(name) }?.key
    }

    private func keyCount(connection: UInt32) -> UInt32? {
        guard let info = self.call(connection, SMCMessage.request(.keyInfo, key: SMCMessage.keyCountKey, dataSize: 0, index: 0)) else {
            return nil
        }

        guard let value = self.call(connection, SMCMessage.request(.readValue, key: SMCMessage.keyCountKey, dataSize: info.dataSize, index: 0)) else {
            return nil
        }

        return SMCMessage.unsignedValue(value.bytes)
    }

    private func key(at index: UInt32, connection: UInt32) -> UInt32? {
        return self.call(connection, SMCMessage.request(.keyAtIndex, key: 0, dataSize: 0, index: index))?.key
    }

    /// The key's reading in °C; `nil` when it cannot be read or is not plausible.
    private func temperature(of key: SMCKey, connection: UInt32) -> Double? {
        guard let answer = self.call(connection, SMCMessage.request(.readValue, key: key.code, dataSize: key.dataSize, index: 0)) else {
            return nil
        }

        let value = SMCMessage.floatValue(answer.bytes)
        guard Self.plausible.contains(value) == true else {
            return nil
        }

        return Double(value)
    }

    /// The answer; `nil` when the call failed or the controller reported an error.
    private func call(_ connection: UInt32, _ request: [UInt8]) -> SMCAnswer? {
        let result = self.api.smcCall(connection, request)
        guard result.status == 0 else {
            return nil
        }

        guard let answer = SMCMessage.answer(from: result.value) else {
            return nil
        }

        guard answer.result == 0 else {
            return nil
        }

        return answer
    }
}
