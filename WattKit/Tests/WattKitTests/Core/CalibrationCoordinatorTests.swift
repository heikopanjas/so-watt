import Foundation
import Testing

@testable import WattKit

struct CalibrationCoordinatorTests {
    /// One run's steps, with each measured calibration reduced to whether it has a peak.
    private enum Step: Equatable {
        case measuring(Processor)
        case measured(Processor)
        case failed(Processor)
        case finished
    }

    private static func steps(of coordinator: CalibrationCoordinator) async -> [Step] {
        var steps: [Step] = []
        for await progress in coordinator.progress {
            switch progress {
                case .measuring(let processor):
                    steps.append(.measuring(processor))
                case .measured(let processor, let calibration):
                    #expect(calibration.peakPowerWatts != nil)
                    steps.append(.measured(processor))
                case .failed(let processor):
                    steps.append(.failed(processor))
                case .finished:
                    steps.append(.finished)
                    return steps
            }
        }

        return steps
    }

    /// A calibration file with an entry for each of `processors`, peaking at 30 W.
    private static func calibrationFile(with processors: [Processor]) throws -> URL {
        let url = URL.temporaryCalibrationFile()
        for processor in processors {
            try CalibrationStore(url: url).save(.peaks(30), of: processor, on: WattKitEnvironment.fakeChip)
        }

        return url
    }

    @Test func calibratesOnlyMissingProcessorsInOrder() async throws {
        let environment = WattKitEnvironment.fake(calibrationURL: try Self.calibrationFile(with: [.cpu]))
        let book = CalibrationBook(environment: environment)
        let coordinator = CalibrationCoordinator(environment: environment, book: book)

        await coordinator.calibrateMissing()

        #expect(await Self.steps(of: coordinator) == [.measuring(.gpu), .measured(.gpu), .measuring(.ane), .measured(.ane), .finished])
        #expect(await book.calibration(of: .cpu)?.peakPowerWatts == 30)
        #expect(await book.calibration(of: .gpu)?.peakPowerWatts != nil)
        #expect(CalibrationStore(url: environment.calibrationURL).calibration(of: .ane, on: WattKitEnvironment.fakeChip)?.peakPowerWatts != nil)
    }

    @Test func failedFirstCalibrationIsStoredWithoutPeak() async {
        let environment = WattKitEnvironment.fake(loadFails: true)
        let book = CalibrationBook(environment: environment)
        let coordinator = CalibrationCoordinator(environment: environment, book: book)

        await coordinator.calibrateMissing()

        #expect(await Self.steps(of: coordinator) == [.measuring(.cpu), .failed(.cpu), .measuring(.gpu), .failed(.gpu), .measuring(.ane), .failed(.ane), .finished])
        #expect(await book.uncalibrated.isEmpty)
        #expect(await book.calibration(of: .cpu) != nil)
        #expect(await book.calibration(of: .cpu)?.peakPowerWatts == nil)
    }

    @Test func nothingMissingRunsNoLoad() async throws {
        let loadRuns = LoadRunCounter()
        let environment = WattKitEnvironment.fake(calibrationURL: try Self.calibrationFile(with: Processor.allCases), loadRuns: loadRuns)
        let coordinator = CalibrationCoordinator(environment: environment, book: CalibrationBook(environment: environment))

        await coordinator.calibrateMissing()

        #expect(loadRuns.value == 0)
    }

    @Test func calibrateAllReplacesEntries() async throws {
        let environment = WattKitEnvironment.fake(calibrationURL: try Self.calibrationFile(with: Processor.allCases))
        let book = CalibrationBook(environment: environment)
        let coordinator = CalibrationCoordinator(environment: environment, book: book)

        await coordinator.calibrateAll()

        #expect(await Self.steps(of: coordinator) == [.measuring(.cpu), .measured(.cpu), .measuring(.gpu), .measured(.gpu), .measuring(.ane), .measured(.ane), .finished])
        #expect(await book.calibration(of: .gpu)?.peakPowerWatts != 30)
    }

    @Test func calibrateAllKeepsEntriesOnFailure() async throws {
        let environment = WattKitEnvironment.fake(calibrationURL: try Self.calibrationFile(with: [.cpu]), loadFails: true)
        let book = CalibrationBook(environment: environment)
        let coordinator = CalibrationCoordinator(environment: environment, book: book)

        await coordinator.calibrateAll()

        #expect(await Self.steps(of: coordinator) == [.measuring(.cpu), .failed(.cpu), .measuring(.gpu), .failed(.gpu), .measuring(.ane), .failed(.ane), .finished])
        #expect(await book.calibration(of: .cpu)?.peakPowerWatts == 30)
        #expect(await book.uncalibrated == [.gpu, .ane])
    }

    @Test func requestDuringARunIsIgnored() async {
        let loadRuns = LoadRunCounter()
        let environment = WattKitEnvironment.fake(loadRuns: loadRuns, calibrationDuration: .milliseconds(200))
        let coordinator = CalibrationCoordinator(environment: environment, book: CalibrationBook(environment: environment))
        var progress = coordinator.progress.makeAsyncIterator()

        let first = Task {
            await coordinator.calibrateAll()
        }
        // The first run is now loading the CPU for 200 ms; the second request arrives during it.
        #expect(await progress.next() == .measuring(.cpu))
        await coordinator.calibrateAll()
        await first.value

        #expect(loadRuns.value == Processor.allCases.count)
    }

    @Test func cancelledRunStoresNothingForTheRest() async {
        let environment = WattKitEnvironment.fake(calibrationDuration: .milliseconds(200))
        let book = CalibrationBook(environment: environment)
        let coordinator = CalibrationCoordinator(environment: environment, book: book)
        var progress = coordinator.progress.makeAsyncIterator()

        let run = Task {
            await coordinator.calibrateMissing()
        }
        #expect(await progress.next() == .measuring(.cpu))
        run.cancel()
        await run.value

        #expect(await progress.next() == .finished)
        #expect(await book.uncalibrated == Processor.allCases)
    }

    @Test(.timeLimit(.minutes(1))) func releasingTheCoordinatorEndsProgress() async throws {
        let environment = WattKitEnvironment.fake()
        var coordinator: CalibrationCoordinator? = CalibrationCoordinator(environment: environment, book: CalibrationBook(environment: environment))
        let progress = try #require(coordinator?.progress)

        coordinator = nil
        var steps = 0
        for await _ in progress {
            steps += 1
        }

        #expect(coordinator == nil)
        #expect(steps == 0)
    }
}
