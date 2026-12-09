/// The hottest temperature of the CPU and of the GPU, from the System Management Controller (`TMP-1`, `TMP-2`).
///
/// Each SMC read takes about 0.2 ms and a chip has over a hundred CPU and GPU sensors, so reading all of them every second
/// would cost more than all other sampling together. Every ``rescanInterval`` it reads all of them and remembers the
/// ``keysPerProcessor`` hottest of each processor; in between it reads only those. Nothing here throws: without the SMC
/// or its sensors there are no temperatures.
///
/// Not `Sendable`: it holds the SMC connection and stays with the task that iterates the ``SamplingEngine``.
final class TemperatureSampler {
    static let rescanInterval: Duration = .seconds(30)
    static let keysPerProcessor = 4

    /// The key name prefixes of each processor's sensors, as Apple silicon names them: `Tp` and `Te` on the CPU's cores,
    /// `Tg` on the GPU.
    static let families: [Processor: [String]] = [.cpu: ["Tp", "Te"], .gpu: ["Tg"]]

    /// Readings outside this range are not temperatures (unused sensors read 0 or garbage).
    static let plausible: ClosedRange<Float> = 1 ... 150

    private let api: any SystemAPI
    private var connection: UInt32?

    /// Every sensor of each processor, listed when the SMC is opened.
    private var sensors: [Processor: [SMCKey]] = [:]
    private var hottest: [Processor: [SMCKey]] = [:]
    private var rescannedAt: ContinuousClock.Instant?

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
            self.rescannedAt = now
            return self.rescan()
        }

        guard let connection = self.connection else {
            return [:]
        }

        return self.hottest.compactMapValues { keys in
            return keys.compactMap { self.temperature(of: $0, connection: connection) }.max()
        }
    }

    private func isRescanDue(at now: ContinuousClock.Instant) -> Bool {
        guard let rescannedAt = self.rescannedAt else {
            return true
        }

        return now - rescannedAt >= Self.rescanInterval
    }

    /// Reads every sensor and keeps the hottest of each processor for the next seconds.
    private func rescan() -> [Processor: Double] {
        guard let (connection, sensors) = self.discoveredSensors() else {
            return [:]
        }

        var temperatures: [Processor: Double] = [:]
        for (processor, keys) in sensors {
            let readings = keys.compactMap { key in
                return self.temperature(of: key, connection: connection).map { (key: key, value: $0) }
            }
            let ranked = readings.sorted { $0.value > $1.value }
            self.hottest[processor] = ranked.prefix(Self.keysPerProcessor).map(\.key)
            temperatures[processor] = ranked.first?.value
        }

        return temperatures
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
        self.sensors = self.listSensors(connection: opened.value)
        return (opened.value, self.sensors)
    }

    /// Every floating-point key of each processor's families.
    private func listSensors(connection: UInt32) -> [Processor: [SMCKey]] {
        var sensors: [Processor: [SMCKey]] = [:]
        guard let count = self.keyCount(connection: connection) else {
            return sensors
        }

        for index in 0 ..< count {
            if let key = self.key(at: index, connection: connection) {
                let name = SMCMessage.name(of: key)
                if let processor = Self.processor(forKeyNamed: name) {
                    if let info = self.call(connection, SMCMessage.request(.keyInfo, key: key, dataSize: 0, index: 0)) {
                        if info.dataType == SMCMessage.floatType {
                            if info.dataSize == 4 {
                                sensors[processor, default: []].append(SMCKey(code: key, dataSize: info.dataSize))
                            }
                        }
                    }
                }
            }
        }

        return sensors
    }

    static func processor(forKeyNamed name: String) -> Processor? {
        return Self.families.first { _, prefixes in
            return prefixes.contains { name.hasPrefix($0) }
        }?.key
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
