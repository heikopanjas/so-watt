import Testing

@testable import WattKit

struct TemperatureSamplerTests {
    private static let start = ContinuousClock.now

    private static func system(_ keys: [FakeSMCKey]) -> FakeSystem {
        let system = FakeSystem()
        system.smcKeys = keys
        return system
    }

    @Test func reportsTheHottestSensorOfEachProcessor() {
        let sampler = TemperatureSampler(api: FakeSystem.typical())

        #expect(sampler.sample(at: Self.start) == [.cpu: 55, .gpu: 42])
    }

    @Test func mapsKeyFamiliesToProcessors() {
        #expect(TemperatureSampler.processor(forKeyNamed: "Tp0V") == .cpu)
        #expect(TemperatureSampler.processor(forKeyNamed: "Te05") == .cpu)
        #expect(TemperatureSampler.processor(forKeyNamed: "Tg0z") == .gpu)
        #expect(TemperatureSampler.processor(forKeyNamed: "Tf04") == nil)
        #expect(TemperatureSampler.processor(forKeyNamed: "TC0P") == nil)
    }

    /// Between rescans only the four hottest keys of each processor are read; a rescan reads all of them again.
    @Test func readsOnlyTheHottestKeysBetweenRescans() {
        let names = ["Tp01", "Tp02", "Tp03", "Tp04", "Tp05", "Tp06"]
        let system = Self.system(zip(names, [40, 41, 60, 62, 64, 66]).map { FakeSMCKey(name: $0, value: Float($1)) })
        let sampler = TemperatureSampler(api: system)

        #expect(sampler.sample(at: Self.start) == [.cpu: 66])
        #expect(system.smcReads["Tp01"] == 1)

        system.smcKeys[2].value = 70
        system.smcKeys[0].value = 90
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [.cpu: 70])
        #expect(system.smcReads["Tp01"] == 1)
        #expect(system.smcReads["Tp03"] == 2)

        #expect(sampler.sample(at: Self.start + TemperatureSampler.rescanInterval) == [.cpu: 90])
        #expect(system.smcReads["Tp01"] == 2)
    }

    /// The GPU's hottest sensor changes with the load, so all its sensors are read every second, not the four hottest.
    @Test func readsEveryGPUSensorEverySecond() {
        let names = ["Tg01", "Tg03", "Tg05", "Tg07", "Tg09", "Tg0B"]
        let system = Self.system(zip(names, [40, 41, 60, 62, 64, 66]).map { FakeSMCKey(name: $0, value: Float($1)) })
        let sampler = TemperatureSampler(api: system)

        #expect(sampler.sample(at: Self.start) == [.gpu: 66])

        system.smcKeys[0].value = 70
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [.gpu: 70])
        #expect(system.smcReads["Tg01"] == 2)
    }

    /// A GPU sensor without a reading at a rescan counts again as soon as it reads; a vanished GPU value does not rescan,
    /// since its sensors are all read anyway.
    @Test func gpuSensorsWithoutAReadingAreReadAgain() {
        let names = ["Tp01", "Tp02", "Tp03", "Tp04", "Tp05", "Tg01", "Tg03"]
        let system = Self.system(zip(names, [40, 50, 51, 52, 53, 50, 52]).map { FakeSMCKey(name: $0, value: Float($1)) })
        let sampler = TemperatureSampler(api: system)
        #expect(sampler.sample(at: Self.start) == [.cpu: 53, .gpu: 52])

        system.smcKeys[6].value = 0
        #expect(sampler.sample(at: Self.start + TemperatureSampler.rescanInterval) == [.cpu: 53, .gpu: 50])

        system.smcKeys[6].value = 60
        #expect(sampler.sample(at: Self.start + TemperatureSampler.rescanInterval + .seconds(1)) == [.cpu: 53, .gpu: 60])

        system.smcKeys[5].value = 0
        system.smcKeys[6].value = 0
        #expect(sampler.sample(at: Self.start + TemperatureSampler.rescanInterval + .seconds(2)) == [.cpu: 53])
        #expect(system.smcReads["Tp01"] == 2)
    }

    /// While the GPU is powered down its `Tg` keys read 0; the die keys around it stand in, and only then (`TMP-4`).
    @Test func gpuFallsBackToDieKeysWhileItsSensorsAreOff() {
        let system = Self.system([
            FakeSMCKey(name: "Tf14", value: 45),
            FakeSMCKey(name: "Tf18", value: 46),
            FakeSMCKey(name: "Tf1D", value: 90),
            FakeSMCKey(name: "Tg01", value: 50),
            FakeSMCKey(name: "Tg03", value: 52)
        ])
        let sampler = TemperatureSampler(api: system)
        #expect(sampler.sample(at: Self.start) == [.gpu: 52])
        #expect(system.smcReads["Tf14"] == nil)

        system.smcKeys[3].value = 0
        system.smcKeys[4].value = 0
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [.gpu: 46])

        system.smcKeys[4].value = 40
        #expect(sampler.sample(at: Self.start + .seconds(2)) == [.gpu: 40])
        #expect(system.smcReads["Tf14"] == 1)
        #expect(system.smcReads["Tf1D"] == nil)
    }

    @Test func mapsFallbackKeysToProcessors() {
        #expect(TemperatureSampler.fallbackProcessor(forKeyNamed: "Tf2A") == .gpu)
        #expect(TemperatureSampler.fallbackProcessor(forKeyNamed: "Tf1D") == nil)
    }

    /// `Tg01` copies `Tg00` + 7.5 °C: once `Tg00` has moved, the copy no longer counts and is not read again.
    @Test func dropsKeysThatCopyAnotherKey() {
        let system = Self.system([FakeSMCKey(name: "Tg00", value: 40), FakeSMCKey(name: "Tg01", value: 47.5), FakeSMCKey(name: "Tg04", value: 41)])
        let sampler = TemperatureSampler(api: system)
        #expect(sampler.sample(at: Self.start) == [.gpu: 47.5])

        system.smcKeys[0].value = 42
        system.smcKeys[1].value = 49.5
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [.gpu: 42])

        #expect(sampler.sample(at: Self.start + .seconds(2)) == [.gpu: 42])
        #expect(sampler.sample(at: Self.start + TemperatureSampler.rescanInterval) == [.gpu: 42])
        #expect(system.smcReads["Tg01"] == 2)
        #expect(system.smcReads["Tg00"] == 4)
    }

    /// A CPU copy found between rescans leaves the hottest keys at once.
    @Test func dropsCPUCopiesFoundBetweenRescans() {
        let names = ["Tp01", "Tp02", "Tp03", "Tp04", "Tp05"]
        let system = Self.system(zip(names, [30, 50, 55, 56, 57]).map { FakeSMCKey(name: $0, value: Float($1)) })
        let sampler = TemperatureSampler(api: system)
        #expect(sampler.sample(at: Self.start) == [.cpu: 57])

        system.smcKeys[2].value = 60
        system.smcKeys[3].value = 61
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [.cpu: 60])

        #expect(sampler.sample(at: Self.start + .seconds(2)) == [.cpu: 60])
        #expect(system.smcReads["Tp04"] == 2)
    }

    /// A parked P-cluster's keys read 40 °C, or nothing for a moment; the kept keys are chosen again at once instead of at
    /// the next rescan.
    @Test(arguments: [Float(40), 0])
    func choosesKeysAgainWhenKeptOnesStopMeasuring(parked: Float) {
        let names = ["Tp01", "Tp1g", "Tp1o", "Tp1x", "Tp25"]
        let system = Self.system(zip(names, [45, 70, 71, 72, 73]).map { FakeSMCKey(name: $0, value: Float($1)) })
        let sampler = TemperatureSampler(api: system)
        #expect(sampler.sample(at: Self.start) == [.cpu: 73])
        #expect(system.smcReads["Tp01"] == 1)

        for index in 1 ..< names.count {
            system.smcKeys[index].value = parked
        }
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [.cpu: 45])
        #expect(system.smcReads["Tp01"] == 2)

        #expect(sampler.sample(at: Self.start + .seconds(2)) == [.cpu: 45])
        #expect(system.smcReads["Tp01"] == 3)
    }

    /// Cooling by less than ``TemperatureSampler/suddenFall`` keeps the chosen keys.
    @Test func keepsTheKeysWhileTheyCool() {
        let names = ["Tp01", "Tp02", "Tp03", "Tp04", "Tp05"]
        let system = Self.system(zip(names, [45, 60, 61, 62, 70]).map { FakeSMCKey(name: $0, value: Float($1)) })
        let sampler = TemperatureSampler(api: system)
        _ = sampler.sample(at: Self.start)

        system.smcKeys[4].value = 63
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [.cpu: 63])
        #expect(system.smcReads["Tp01"] == 1)
    }

    @Test func skipsImplausibleValuesOtherTypesAndOtherKeys() {
        let system = Self.system([
            FakeSMCKey(name: "Tp01", value: 0),
            FakeSMCKey(name: "Tp02", value: 200),
            FakeSMCKey(name: "Tp03", type: "ui8 ", size: 1, value: 99),
            FakeSMCKey(name: "Tp04", size: 2, value: 98),
            FakeSMCKey(name: "TC01", value: 97),
            FakeSMCKey(name: "Tp05", value: 45),
            FakeSMCKey(name: "Tg01", value: -5)
        ])
        let sampler = TemperatureSampler(api: system)

        #expect(sampler.sample(at: Self.start) == [.cpu: 45])
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [.cpu: 45])
        #expect(system.smcReads["TC01"] == nil)
    }

    @Test func sensorThatStopsReadingLeavesTheProcessorOut() {
        let system = Self.system([FakeSMCKey(name: "Tg01", value: 50)])
        let sampler = TemperatureSampler(api: system)
        #expect(sampler.sample(at: Self.start) == [.gpu: 50])

        system.smcKeys[0].value = 0
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [:])
        #expect(sampler.sample(at: Self.start + TemperatureSampler.rescanInterval) == [:])
    }

    @Test func withoutTheSMCThereAreNoTemperaturesUntilItOpens() {
        let system = FakeSystem.typical()
        system.smcOpenStatus = -1
        let sampler = TemperatureSampler(api: system)

        #expect(sampler.sample(at: Self.start) == [:])
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [:])

        system.smcOpenStatus = 0
        #expect(sampler.sample(at: Self.start + TemperatureSampler.rescanInterval) == [.cpu: 55, .gpu: 42])
    }

    @Test func closesTheConnection() {
        let system = FakeSystem.typical()
        var sampler: TemperatureSampler? = TemperatureSampler(api: system)
        _ = sampler?.sample(at: Self.start)
        #expect(system.smcOpenConnections == 1)

        sampler = nil
        #expect(system.smcOpenConnections == 0)
        #expect(sampler == nil)
    }

    /// Commands 9 (key info), 8 (key at index) and 5 (read value).
    @Test(arguments: [UInt8(9), 8, 5])
    func failedCallsGiveNoTemperatures(command: UInt8) {
        let system = FakeSystem.typical()
        system.smcFailingCommands = [command: -1]

        #expect(TemperatureSampler(api: system).sample(at: Self.start) == [:])
    }

    @Test func failedReadAfterDiscoveryLeavesTheProcessorOut() {
        let system = FakeSystem.typical()
        let sampler = TemperatureSampler(api: system)
        #expect(sampler.sample(at: Self.start) == [.cpu: 55, .gpu: 42])

        system.smcFailingCommands = [5: -1]
        #expect(sampler.sample(at: Self.start + .seconds(1)) == [:])
    }

    @Test func controllerErrorsAndShortAnswersGiveNoTemperatures() {
        let unknown = FakeSystem.typical()
        unknown.smcErrorKeys = ["Tp01"]
        #expect(TemperatureSampler(api: unknown).sample(at: Self.start) == [.cpu: 48, .gpu: 42])

        let noCount = FakeSystem.typical()
        noCount.smcErrorKeys = ["#KEY"]
        #expect(TemperatureSampler(api: noCount).sample(at: Self.start) == [:])

        let truncated = FakeSystem.typical()
        truncated.smcTruncatesAnswers = true
        #expect(TemperatureSampler(api: truncated).sample(at: Self.start) == [:])
    }
}
