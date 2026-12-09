import Foundation
import Testing

@testable import WattKit

struct WattKitEnvironmentTests {
    @Test func liveUsesTheAppsFileAndRealHardware() {
        let live = WattKitEnvironment.live

        #expect(live.calibrationURL.path(percentEncoded: false).hasSuffix("/Library/Application Support/SoWatt/calibration.json"))
        #expect(live.calibrationDuration == .seconds(10))
        #expect(live.sampleInterval == .milliseconds(250))
        #expect(live.makeIOReportAPI() is LiveIOReport)
        #expect(live.makeLoadGenerator(.gpu) is GPULoadGenerator)
        #expect(live.makeSystemAPI() is LiveSystem)
        #expect(live.chipName() == SystemInfo.chipName())
    }
}
