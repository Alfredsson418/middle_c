/// One written note or rest: a value, perhaps dotted. Lengths are counted in sixteenths.
public struct RhythmSymbol: Sendable, Hashable {
    public enum Value: Int, Sendable, CaseIterable {
        case sixteenth = 1, eighth = 2, quarter = 4, half = 8, whole = 16

        /// Flags on a single note, or beams in a group.
        public var flagCount: Int {
            switch self {
            case .sixteenth: 2
            case .eighth: 1
            default: 0
            }
        }
    }

    public let value: Value
    public let isDotted: Bool
    public let isRest: Bool
    /// One of three in the time of two.
    public let isTriplet: Bool

    public init(_ value: Value, dotted: Bool = false, rest: Bool = false, triplet: Bool = false) {
        precondition(!(dotted && value == .sixteenth), "a dotted sixteenth doesn't fit the grid of sixteenths")
        self.value = value
        isDotted = dotted
        isRest = rest
        isTriplet = triplet
    }

    /// In sixteenths, as written: a triplet's notes sound two thirds of it. A dot adds half the value.
    public var length: Int { isDotted ? value.rawValue * 3 / 2 : value.rawValue }
}

/// A beam between notes of one figure, or a stub on a single note when `first == last`.
public struct RhythmBeam: Sendable, Hashable {
    /// 1 is the beam eighths share, 2 the extra one for sixteenths.
    public let level: Int
    /// Indices into the figure's symbols.
    public let first: Int
    public let last: Int
    /// Which way a stub points; nil for a full beam.
    public let stubPointsRight: Bool?
}

/// The building blocks of a rhythm, each starting on a beat and filling whole beats. They're what's read at a glance,
/// so they're also what practice picks and what stats are kept for. Raw values are stats keys: don't rename.
public enum RhythmFigure: String, CaseIterable, Codable, Sendable {
    case quarter, half, dottedHalf, whole, quarterRest
    case eighths, offbeatEighth
    case dottedQuarterEighth, eighthQuarterEighth
    case sixteenths, eighthTwoSixteenths, twoSixteenthsEighth, dottedEighthSixteenth, sixteenthEighthSixteenth
    case eighthTriplet, quarterEighthTriplet, quarterTriplet
    /// In compound time, where a beat is a dotted quarter: three eighths.
    case compoundBeat, compoundHold, compoundRest, compoundEighths, compoundLongShort, compoundDotted

    public var symbols: [RhythmSymbol] {
        switch self {
        case .quarter: [.init(.quarter)]
        case .half: [.init(.half)]
        case .dottedHalf: [.init(.half, dotted: true)]
        case .whole: [.init(.whole)]
        case .quarterRest: [.init(.quarter, rest: true)]
        case .eighths: [.init(.eighth), .init(.eighth)]
        case .offbeatEighth: [.init(.eighth, rest: true), .init(.eighth)]
        case .dottedQuarterEighth: [.init(.quarter, dotted: true), .init(.eighth)]
        case .eighthQuarterEighth: [.init(.eighth), .init(.quarter), .init(.eighth)]
        case .sixteenths: Array(repeating: .init(.sixteenth), count: 4)
        case .eighthTwoSixteenths: [.init(.eighth), .init(.sixteenth), .init(.sixteenth)]
        case .twoSixteenthsEighth: [.init(.sixteenth), .init(.sixteenth), .init(.eighth)]
        case .dottedEighthSixteenth: [.init(.eighth, dotted: true), .init(.sixteenth)]
        case .sixteenthEighthSixteenth: [.init(.sixteenth), .init(.eighth), .init(.sixteenth)]
        case .eighthTriplet: Array(repeating: .init(.eighth, triplet: true), count: 3)
        case .quarterEighthTriplet: [.init(.quarter, triplet: true), .init(.eighth, triplet: true)]
        case .quarterTriplet: Array(repeating: .init(.quarter, triplet: true), count: 3)
        case .compoundBeat: [.init(.quarter, dotted: true)]
        case .compoundHold: [.init(.half, dotted: true)]
        case .compoundRest: [.init(.quarter, dotted: true, rest: true)]
        case .compoundEighths: Array(repeating: .init(.eighth), count: 3)
        case .compoundLongShort: [.init(.quarter), .init(.eighth)]
        case .compoundDotted: [.init(.eighth, dotted: true), .init(.sixteenth), .init(.eighth)]
        }
    }

    /// Its beat is a dotted quarter, so it only goes with others like it.
    public var isCompound: Bool {
        switch self {
        case .compoundBeat, .compoundHold, .compoundRest, .compoundEighths, .compoundLongShort, .compoundDotted: true
        default: false
        }
    }

    /// The length of its beat: a quarter, or a dotted quarter.
    public var ticksPerBeat: Int { isCompound ? Score.ticksPerQuarter * 3 / 2 : Score.ticksPerQuarter }

    public var beats: Int { symbols.reduce(0) { $0 + $1.ticks } / ticksPerBeat }

    /// Where each symbol starts, in beats from the figure's own start.
    public var offsets: [Double] {
        var ticks = 0
        return symbols.map { symbol in
            defer { ticks += symbol.ticks }
            return Double(ticks) / Double(ticksPerBeat)
        }
    }

    public var noteCount: Int { symbols.count { !$0.isRest } }

    /// "quarter note", for descriptions.
    public var title: String {
        switch self {
        case .quarter: "Quarter note"
        case .half: "Half note"
        case .dottedHalf: "Dotted half note"
        case .whole: "Whole note"
        case .quarterRest: "Quarter rest"
        case .eighths: "Two eighths"
        case .offbeatEighth: "Eighth rest, eighth"
        case .dottedQuarterEighth: "Dotted quarter, eighth"
        case .eighthQuarterEighth: "Eighth, quarter, eighth"
        case .sixteenths: "Four sixteenths"
        case .eighthTwoSixteenths: "Eighth, two sixteenths"
        case .twoSixteenthsEighth: "Two sixteenths, eighth"
        case .dottedEighthSixteenth: "Dotted eighth, sixteenth"
        case .sixteenthEighthSixteenth: "Sixteenth, eighth, sixteenth"
        case .eighthTriplet: "Triplet"
        case .quarterEighthTriplet: "Triplet, long-short"
        case .quarterTriplet: "Quarter-note triplet"
        case .compoundBeat: "Dotted quarter"
        case .compoundHold: "Dotted half"
        case .compoundRest: "Dotted quarter rest"
        case .compoundEighths: "Three eighths"
        case .compoundLongShort: "Quarter, eighth"
        case .compoundDotted: "Dotted eighth, sixteenth, eighth"
        }
    }

    public static let statsPrefix = "rhythm:"
    public var statsKey: String { Self.statsPrefix + rawValue }

    /// Whether it may start on this beat (from 0) of a bar. In 4/4, two-beat figures start on beat 1 or 3, so the middle
    /// of the bar is always easy to see.
    public func fits(atBeat beat: Int, beatsPerBar: Int) -> Bool {
        guard beat + beats <= beatsPerBar else { return false }
        switch beats {
        case 1: return true
        case 2: return beatsPerBar != 4 || beat.isMultiple(of: 2)
        default: return beat == 0
        }
    }

    /// Notes shorter than a quarter that fall in the same beat are joined by beams.
    public var beams: [RhythmBeam] {
        guard beats == 1, noteCount > 1, symbols.allSatisfy({ $0.isRest || $0.value.flagCount > 0 }) else { return [] }
        return RhythmBeam.beams(for: symbols)
    }
}

/// How much is in the mix. The first four each keep the figures of the ones before. Triplets go with quarters and eighths, which they're
/// easily mixed up with; compound time has figures of its own.
public enum RhythmLevel: String, CaseIterable, Codable, Sendable {
    case quarters, eighths, offbeats, sixteenths, triplets, compound

    public var title: String {
        switch self {
        case .quarters: "Quarters and Halves"
        case .eighths: "Eighths"
        case .offbeats: "Dotted and Off-Beat"
        case .sixteenths: "Sixteenths"
        case .triplets: "Triplets"
        case .compound: "In 6/8"
        }
    }

    public var newFigures: [RhythmFigure] {
        switch self {
        case .quarters: [.quarter, .half, .dottedHalf, .whole, .quarterRest]
        case .eighths: [.eighths, .offbeatEighth]
        case .offbeats: [.dottedQuarterEighth, .eighthQuarterEighth]
        case .sixteenths: [.sixteenths, .eighthTwoSixteenths, .twoSixteenthsEighth, .dottedEighthSixteenth,
                           .sixteenthEighthSixteenth]
        case .triplets: [.eighthTriplet, .quarterEighthTriplet, .quarterTriplet]
        case .compound: [.compoundBeat, .compoundHold, .compoundRest, .compoundEighths, .compoundLongShort, .compoundDotted]
        }
    }

    /// Its beats are dotted quarters.
    public var isCompound: Bool { self == .compound }

    /// "3/4", or "9/8" for as many beats in compound time.
    public func meter(beats: Int) -> String { isCompound ? "\(beats * 3)/8" : "\(beats)/4" }

    public var figures: [RhythmFigure] {
        switch self {
        case .triplets: Self.offbeats.figures + newFigures
        case .compound: newFigures
        default: Self.allCases.prefix(through: Self.allCases.firstIndex(of: self)!).flatMap(\.newFigures)
        }
    }
}
