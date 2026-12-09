import CoreML
import Testing
import Vision

@testable import WattKit

struct ANELoadGeneratorTests {
    @Test func pinsNeuralEngineAndCountsRequests() throws {
        let classifier = FakeImageClassifier.withAllDevices()

        let iterations = try ANELoadGenerator(classifier: classifier).run(for: .milliseconds(5))

        #expect(iterations == classifier.classifications)
        #expect(iterations > 0)
        let device = try #require(classifier.selectedDevice)
        #expect(device.isNeuralEngine == true)
    }

    @Test(arguments: [[:], [.main: []]] as [[VNComputeStage: [MLComputeDevice]]])
    func withoutNeuralEngineThrows(devices: [VNComputeStage: [MLComputeDevice]]) {
        #expect(throws: ANELoadError.noNeuralEngine) {
            try ANELoadGenerator(classifier: FakeImageClassifier(devices: devices)).run(for: .milliseconds(5))
        }
    }
}
