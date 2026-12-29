/// How well a note is known, for display (the heatmap). Separate from selection weights: selection
/// compares speed with your *own* median so it keeps adapting, while mastery uses fixed thresholds so that
/// the heatmap means the same thing next month.
public enum Mastery {
    /// Response time counted as fluent (full speed score) and as too slow (zero speed score).
    public static let fluentTime = 1.5
    public static let slowTime = 5.0
    public static let accuracyShare = 0.7

    /// What a stat's time measures, which decides what counts as good.
    public enum Measure: Sendable {
        /// Seconds to answer.
        case responseTime
        /// Seconds off the beat (Rhythm Reading). A rest has none, and counts as exact.
        case beatDistance
        /// How far from a steady pace, as a share of the time between two notes (Scale Practice).
        case unevenness
        /// Nothing: only how often it's right counts (Loud and Soft).
        case none

        var best: Double {
            switch self {
            case .responseTime: fluentTime
            case .beatDistance: 0.02
            case .unevenness: 0.06
            case .none: 0
            }
        }
        var worst: Double {
            switch self {
            case .responseTime: slowTime
            case .beatDistance: 0.08
            case .unevenness: 0.25
            case .none: 1
            }
        }
    }

    /// 0…1, or nil for a note never attempted. 70% smoothed accuracy, 30% speed.
    /// A note answered correctly but never quickly tops out at 0.7.
    public static func score(_ stats: NoteStats?, measure: Measure = .responseTime) -> Double? {
        guard let stats, stats.attempts > 0 else { return nil }
        if measure == .none { return stats.smoothedAccuracy }
        let speed = stats.averageResponseTime.map { time in
            min(1, max(0, (measure.worst - time) / (measure.worst - measure.best)))
        } ?? (measure == .beatDistance && stats.correct > 0 ? 1 : 0)
        return accuracyShare * stats.smoothedAccuracy + (1 - accuracyShare) * speed
    }

    /// Five ordered tiers for colouring, 0 (needs work) … 4 (mastered). Even 0.2-wide bands.
    public static let tierCount = 5

    public static func tier(for score: Double) -> Int {
        min(tierCount - 1, max(0, Int(score * Double(tierCount))))
    }

    public static let tierNames = ["Needs work", "Shaky", "Getting there", "Solid", "Mastered"]
}

/// Grid layout for one clef's heatmap: one column per staff position (low to high), one row per
/// accidental (sharp on top, as it sounds higher). Cells are nil where there's nothing to practise,
/// e.g. E♯ when rare spellings are off.
public struct HeatmapGrid: Sendable, Equatable {
    public let clef: Clef
    public let columns: [SpelledPitch]
    public let rows: [Accidental]
    /// `cells[row][column]`
    public let cells: [[PracticeItem?]]

    public init(clef: Clef, range: NoteRange, includeAccidentals: Bool, includeRareSpellings: Bool) {
        self.clef = clef
        columns = range.naturals
        rows = includeAccidentals ? [.sharp, .natural, .flat] : [.natural]
        let allowed = Set(range.pitches(includeAccidentals: includeAccidentals, includeRareSpellings: includeRareSpellings))
        cells = rows.map { accidental in
            range.naturals.map { natural in
                let pitch = SpelledPitch(natural.letter, accidental, octave: natural.octave)
                return allowed.contains(pitch) ? PracticeItem(pitch: pitch, clef: clef) : nil
            }
        }
    }

    public var items: [PracticeItem] { cells.flatMap { $0.compactMap { $0 } } }
}
