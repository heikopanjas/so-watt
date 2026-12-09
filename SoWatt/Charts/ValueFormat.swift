import Foundation

/// The current values next to the graphs, in the user's locale. A missing value reads `–`, never 0 (`UI-9`).
enum ValueFormat {
    static let unavailable = "–"

    /// `23 %` for a load of 23.
    static func load(_ percent: Double?) -> String {
        guard let percent else {
            return Self.unavailable
        }

        return (percent / 100).formatted(.percent.precision(.fractionLength(0)))
    }

    /// `67 °C` for 67.4 °C, in the unit the user's region prefers.
    static func temperature(_ celsius: Double?) -> String {
        guard let celsius else {
            return Self.unavailable
        }

        let measurement = Measurement(value: celsius, unit: UnitTemperature.celsius)
        return measurement.formatted(.measurement(width: .abbreviated, usage: .weather, numberFormatStyle: .number.precision(.fractionLength(0))))
    }

    /// `4.2 W` for 4.2 watts.
    static func power(_ watts: Double?) -> String {
        guard let watts else {
            return Self.unavailable
        }

        return Measurement(value: watts, unit: UnitPower.watts).formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(1))))
    }

    /// `12.3 MB/s` for network and disk throughput, in decimal units as network speeds are given (`NET-1`, `DSK-1`).
    static func rate(_ bytesPerSecond: Double?) -> String {
        guard let bytesPerSecond else {
            return Self.unavailable
        }

        // Below 1 kB/s reads 0 kB/s: the byte formatter would spell out "Zero" or switch to bytes, and the interface counters
        // move in 1 KiB steps anyway.
        guard bytesPerSecond >= 1_000 else {
            let zero = Measurement(value: 0, unit: UnitInformationStorage.kilobytes).formatted(.measurement(width: .abbreviated, usage: .asProvided))
            return String(localized: "\(zero)/s")
        }

        let amount = Int64(bytesPerSecond.rounded()).formatted(.byteCount(style: .decimal))
        return String(localized: "\(amount)/s")
    }

    /// `27.6 GB` for memory, in the units Activity Monitor uses (`MEM-1`).
    static func memory(_ bytes: UInt64) -> String {
        return Int64(clamping: bytes).formatted(.byteCount(style: .memory))
    }

    /// `180 GB` for disk space, in the units Finder uses (`DSK-1`).
    static func fileSize(_ bytes: UInt64) -> String {
        return Int64(clamping: bytes).formatted(.byteCount(style: .file))
    }
}
