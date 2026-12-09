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
