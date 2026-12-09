import SwiftUI
import WattKit

/// The memory pressure level as a coloured SF Symbol with its label, for a caption (`MEM-2`).
struct PressureIndicator: View {
    let pressure: MemoryPressure?

    var body: some View {
        return HStack(spacing: 3) {
            Image(systemName: PressureStatus.symbol(for: self.pressure))
                .foregroundStyle(self.symbolColor)
            Text(PressureStatus.label(for: self.pressure))
        }
    }

    private var symbolColor: Color {
        guard let pressure = self.pressure else {
            return ChartPalette.secondaryText
        }

        return ChartPalette.color(for: pressure)
    }
}
