import Foundation
import Testing
import WattKit

@testable import SoWatt

struct RowVisibilityTests {
    private static let rows = PanelRows(
        interfaces: [PanelRow(id: "en0", name: "Wi-Fi"), PanelRow(id: "en10", name: "Thunderbolt Ethernet")],
        disks: [PanelRow(id: "disk0", name: "Macintosh HD"), PanelRow(id: "disk4", name: "Backup")]
    )

    /// A throwaway defaults domain, so the tests never touch the app's settings.
    private static func defaults() throws -> UserDefaults {
        let name = "RowVisibilityTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func everyRowIsShownByDefault() throws {
        let visibility = RowVisibility(defaults: try Self.defaults())

        #expect(visibility.shownProcessors == Processor.allCases)
        #expect(visibility.showsMemory == true)
        #expect(visibility.shown(Self.rows) == Self.rows)
    }

    @Test func hiddenRowsAreLeftOut() {
        var visibility = RowVisibility(hiddenKeys: [])
        visibility[RowVisibility.key(processor: .gpu)] = false
        visibility[RowVisibility.memoryKey] = false
        visibility[RowVisibility.key(interface: PanelRow(id: "en0", name: "Wi-Fi"))] = false
        visibility[RowVisibility.key(disk: PanelRow(id: "disk7", name: "Backup"))] = false

        #expect(visibility.shownProcessors == [.cpu, .ane])
        #expect(visibility.showsMemory == false)
        #expect(visibility.shown(Self.rows).interfaces.map(\.id) == ["en10"])
        // Keyed by volume name: the disk stays hidden under a new BSD name.
        #expect(visibility.shown(Self.rows).disks.map(\.id) == ["disk0"])

        visibility[RowVisibility.key(processor: .gpu)] = true
        #expect(visibility.shownProcessors == Processor.allCases)
    }

    @Test func choiceIsStored() throws {
        let defaults = try Self.defaults()
        var visibility = RowVisibility(defaults: defaults)
        visibility[RowVisibility.key(processor: .cpu)] = false
        visibility.save(to: defaults)

        #expect(RowVisibility(defaults: defaults) == visibility)
        #expect(RowVisibility(defaults: defaults).shownProcessors == [.gpu, .ane])
    }

    /// The ANE switch of 0.11 carries over, and is gone once the new setting is stored.
    @Test func switchedOffANECarriesOver() throws {
        let defaults = try Self.defaults()
        defaults.set(false, forKey: "showsANE")
        let visibility = RowVisibility(defaults: defaults)

        #expect(visibility.shownProcessors == [.cpu, .gpu])

        visibility.save(to: defaults)
        #expect(defaults.object(forKey: "showsANE") == nil)
        #expect(RowVisibility(defaults: defaults) == visibility)
    }
}
