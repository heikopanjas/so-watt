/// Finds the SMC keys that only copy the key listed before them, plus a fixed offset (`TMP-3`).
///
/// On M3 Max a third of the CPU and GPU keys read exactly their predecessor plus 0, 4.9, 5.1, 5.5, 5.9, 7.5 or 7.8 °C. The
/// hottest key would then be a copy, several degrees above every sensor, and which copy is hottest changes with the load. A
/// key is a copy when its offset to the key before it stays within ``tolerance`` while that key moves by at least
/// ``minimumMovement``. Each key is decided once, at the first reading where its predecessor has moved that far while both
/// were measuring.
struct SensorCopyFilter {
    /// How far the predecessor must move before a constant offset counts. Real sensors next to each other drift apart by more
    /// than 0.2 °C over such a move.
    static let minimumMovement = 1.0

    /// Copies keep their offset to within float rounding (4 µ°C measured).
    static let tolerance = 0.0001

    private struct Candidate {
        let key: UInt32
        var source: UInt32
        var start: (key: Double, source: Double)?
    }

    private var candidates: [Candidate]

    /// `keys` in the order the SMC lists them.
    init(keys: [SMCKey]) {
        self.candidates = zip(keys.dropFirst(), keys).map { Candidate(key: $0.code, source: $1.code, start: nil) }
    }

    /// The keys that `readings` (key code to °C) show to be copies. A key not yet decided needs itself and its predecessor
    /// in the same readings. Copies are not read again, so a key compared with one is compared with what that copy copies
    /// from then on.
    mutating func copies(in readings: [UInt32: Double]) -> Set<UInt32> {
        var sources: [UInt32: UInt32] = [:]
        var undecided: [Candidate] = []
        for var candidate in self.candidates {
            if let isCopy = Self.isCopy(&candidate, readings: readings) {
                if isCopy == true {
                    sources[candidate.key] = candidate.source
                }
            }
            else {
                undecided.append(candidate)
            }
        }

        self.candidates = undecided.map { candidate in
            var rooted = candidate
            while let source = sources[rooted.source] {
                rooted.source = source
                rooted.start = nil
            }

            return rooted
        }
        return Set(sources.keys)
    }

    /// `nil` while the candidate cannot be decided yet; the first reading of both keys becomes its start.
    private static func isCopy(_ candidate: inout Candidate, readings: [UInt32: Double]) -> Bool? {
        guard let value = readings[candidate.key] else {
            return nil
        }

        guard let source = readings[candidate.source] else {
            return nil
        }

        guard let start = candidate.start else {
            candidate.start = (value, source)
            return nil
        }

        guard abs(source - start.source) >= Self.minimumMovement else {
            return nil
        }

        // Parked sensors all read the same placeholder (40 °C on M3 Max), so an offset of exactly 0 on one side only means
        // one of the readings was parked: compare from this reading instead.
        let offset = value - source
        let startOffset = start.key - start.source
        if (offset == 0) != (startOffset == 0) {
            candidate.start = (value, source)
            return nil
        }

        return abs(offset - startOffset) < Self.tolerance
    }
}
