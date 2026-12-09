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

    /// `4.2 W` for 4.2 watts.
    static func power(_ watts: Double?) -> String {
        guard let watts else {
            return Self.unavailable
        }

        return Measurement(value: watts, unit: UnitPower.watts).formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(1))))
    }
}
