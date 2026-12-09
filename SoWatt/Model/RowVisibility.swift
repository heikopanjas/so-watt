import Foundation
import WattKit

/// Which panel rows the user switched off in Settings (`UI-15d`). Every row is shown unless its key is hidden, so an
/// interface or disk seen for the first time shows up. Interfaces are keyed by BSD name, which macOS keeps per port; disks
/// by volume name, since a disk's BSD name changes when it is plugged in again.
struct RowVisibility: Equatable {
    private static let defaultsKey = "hiddenRows"

    /// Before every row could be hidden, only the ANE could.
    private static let legacyANEKey = "showsANE"

    static let memoryKey = "memory"

    private(set) var hiddenKeys: Set<String>

    init(hiddenKeys: Set<String>) {
        self.hiddenKeys = hiddenKeys
    }

    /// The stored choice; an ANE switched off before keeps its row hidden.
    init(defaults: UserDefaults) {
        if let keys = defaults.stringArray(forKey: Self.defaultsKey) {
            self.hiddenKeys = Set(keys)
            return
        }

        self.hiddenKeys = []
        if defaults.object(forKey: Self.legacyANEKey) as? Bool == false {
            self.hiddenKeys.insert(Self.key(processor: .ane))
        }
    }

    static func key(processor: Processor) -> String {
        return "processor.\(processor.rawValue)"
    }

    static func key(interface: PanelRow) -> String {
        return "interface.\(interface.id)"
    }

    static func key(disk: PanelRow) -> String {
        return "disk.\(disk.name)"
    }

    /// Whether the row with `key` is shown; a binding for the settings toggles.
    subscript(key: String) -> Bool {
        get {
            return self.hiddenKeys.contains(key) == false
        }
        set {
            if newValue == true {
                self.hiddenKeys.remove(key)
            }
            else {
                self.hiddenKeys.insert(key)
            }
        }
    }

    /// The processor rows to show and sample, in display order.
    var shownProcessors: [Processor] {
        return Processor.allCases.filter { self[Self.key(processor: $0)] }
    }

    var showsMemory: Bool {
        return self[Self.memoryKey]
    }

    /// The shown ones of `rows`.
    func shown(_ rows: PanelRows) -> PanelRows {
        return PanelRows(interfaces: rows.interfaces.filter { self[Self.key(interface: $0)] }, disks: rows.disks.filter { self[Self.key(disk: $0)] })
    }

    func save(to defaults: UserDefaults) -> Void {
        defaults.set(self.hiddenKeys.sorted(), forKey: Self.defaultsKey)
        defaults.removeObject(forKey: Self.legacyANEKey)
    }
}
