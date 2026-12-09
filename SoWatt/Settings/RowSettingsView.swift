import SwiftUI
import WattKit

/// The Rows tab: one toggle per panel row (`UI-15d`). Interfaces and disks are listed while they are connected.
struct RowSettingsView: View {
    @Bindable var model: AppModel

    private static func rowName(of processor: Processor) -> String {
        switch processor {
            case .cpu:
                return String(localized: "CPU")
            case .gpu:
                return String(localized: "GPU")
            case .ane:
                return String(localized: "Neural Engine (ANE)")
        }
    }

    var body: some View {
        return Form {
            Section {
                ForEach(Processor.allCases, id: \.self) { processor in
                    Toggle(Self.rowName(of: processor), isOn: self.$model.visibility[RowVisibility.key(processor: processor)])
                }
                Toggle("Memory", isOn: self.$model.visibility[RowVisibility.memoryKey])
                // The last row, not a footer: a grouped form lays out a footer that follows a toggle beside that toggle,
                // outside the section's box. As the last row it is still drawn below the box, like a footer.
                Text("A switched-off CPU, GPU or ANE row is not measured at all, which lowers So, watt?'s own CPU use. Interfaces and disks are listed while they are connected.")
                    .foregroundStyle(.secondary)
            } header: {
                Text("Rows")
            }

            if self.model.rows.interfaces.isEmpty == false {
                Section {
                    ForEach(self.model.rows.interfaces) { interface in
                        Toggle(interface.name, isOn: self.$model.visibility[RowVisibility.key(interface: interface)])
                    }
                } header: {
                    Text("Network")
                }
            }

            if self.model.rows.disks.isEmpty == false {
                Section {
                    ForEach(self.model.rows.disks) { disk in
                        Toggle(disk.name, isOn: self.$model.visibility[RowVisibility.key(disk: disk)])
                    }
                } header: {
                    Text("Disks")
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}
