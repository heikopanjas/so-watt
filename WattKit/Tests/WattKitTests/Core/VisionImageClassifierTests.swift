import CoreML
import Testing

@testable import WattKit

/// Runs the real Vision calls once, on the CPU so the test doesn't depend on the Neural Engine.
struct VisionImageClassifierTests {
    @Test func classifiesOnCPU() throws {
        let classifier = VisionImageClassifier()
        let devices = try classifier.computeStageDevices()[.main] ?? []
        let cpu = try #require(
            devices.first { device in
                if case .cpu = device {
                    return true
                }

                return false
            })

        classifier.setMainStageDevice(cpu)
        try classifier.classify()
    }
}
