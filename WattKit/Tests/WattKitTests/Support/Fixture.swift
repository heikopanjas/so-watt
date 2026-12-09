import Foundation
import Testing

@testable import WattKit

/// Recorded `sysq dump --group PMP0 --group "Energy Model" --json` output, one second apart.
enum Fixture: String {
    /// M3 Max, macOS 15.8, no ANE work.
    case idle = "m3max-macos15-idle"

    /// M3 Max, macOS 15.8, during `sysq load --ane`. `ANE-FAST-AF-BW` is 60.2 % above its floor, Energy Model `ANE0` reads 1909 mJ.
    case load = "m3max-macos15-load"

    func channels() throws -> [ChannelSample] {
        let url = try #require(Bundle.module.url(forResource: self.rawValue, withExtension: "json", subdirectory: "Fixtures"))
        return try JSONDecoder().decode([ChannelSample].self, from: Data(contentsOf: url))
    }
}
