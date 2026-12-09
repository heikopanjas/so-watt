import Foundation
import Testing

@testable import WattKit

/// Every Mac has memory, a loopback interface and a root volume, so these run in the normal suite and cover the live
/// adapter; comparisons with other tools are in ``HardwareTests``.
struct LiveSystemTests {
    private let system = LiveSystem()

    @Test func readsMemory() {
        #expect(self.system.virtualMemoryPages().status == 0)
        #expect(self.system.sysctlInteger("hw.memsize").value > 0)
        #expect(self.system.sysctlInteger("hw.pagesize").value > 0)
    }

    @Test func readsNetworkInterfaces() throws {
        #expect(self.system.interfaceList().status == 0)
        let counters = try #require(InterfaceCounterParser.counters(in: self.system.interfaceList()))
        // The name after each interface message is the real one: loopback is always index 1.
        #expect(counters[1]?.name == "lo0")
        #expect(self.system.interfaceAddresses().contains { $0.name == "lo0" })
        _ = self.system.hardwarePorts()
    }

    /// Every Apple silicon Mac has an SMC that names its key count.
    @Test func talksToTheSMC() throws {
        let opened = self.system.smcOpen()
        #expect(opened.status == 0)
        defer {
            self.system.smcClose(opened.value)
        }

        let request = SMCMessage.request(.keyInfo, key: SMCMessage.keyCountKey, dataSize: 0, index: 0)
        let answer = try #require(SMCMessage.answer(from: self.system.smcCall(opened.value, request).value))
        #expect(answer.result == 0)
        #expect(answer.dataSize == 4)
    }

    @Test func findsTheRootVolumeOnAPhysicalDisk() throws {
        let root = try #require(self.system.mountedFileSystems().first { $0.mountPoint == "/" })

        #expect(DiskSelection.isCandidate(root) == true)
        #expect(self.system.volumeCapacity(of: URL(filePath: root.mountPoint)).totalCapacity != nil)

        let device = try #require(DiskLocator.device(forVolumeDevice: DiskSelection.bsdName(of: root), api: self.system))
        #expect(device.isInternal == true)
        #expect(DiskLocator.counters(driver: device.driver, api: self.system) != nil)
        self.system.ioRelease(device.driver)
    }
}
