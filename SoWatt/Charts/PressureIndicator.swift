import SwiftUI
import WattKit

/// The memory pressure level as a coloured SF Symbol with its label, in the same box the graphs use (`MEM-2`).
struct PressureIndicator: View {
    let pressure: MemoryPressure?

    var body: some View {
        return HStack(spacing: 6) {
            Image(systemName: PressureStatus.symbol(for: self.pressure))
                .foregroundStyle(self.symbolColor)
            Text(PressureStatus.label(for: self.pressure))
                .foregroundStyle(ChartPalette.primaryText)
        }
        .font(.subheadline)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(ChartPalette.plotBackground)
        .clipShape(.rect(cornerRadius: 4))
    }

    private var symbolColor: Color {
        guard let pressure = self.pressure else {
            return ChartPalette.secondaryText
        }

        return ChartPalette.color(for: pressure)
    }
}
