/// Where the parts of a chord go: stem direction, which noteheads sit on the other side of the stem, which
/// column each accidental takes, and the ledger lines. Positions only; the app turns them into points.
///
/// Rules (standard engraving, simplified for quarter-note chords on one stem):
/// - **Stem:** the note furthest from the middle line decides: further below, stem up; further above or a tie,
///   stem down. A single note follows `StemDirection(staffPosition:)`.
/// - **Seconds:** two heads a step apart can't sit side by side on the same side of the stem. Walking from the
///   stem's start (bottom for stem up, top for stem down), a head a second away from a head on the normal side
///   moves to the other side of the stem. A cluster of three alternates: normal, flipped, normal.
/// - **Accidentals:** placed top to bottom, each in the column nearest the heads where it doesn't collide with
///   one already there. Two accidentals share a column only if they're at least a 7th apart (6 positions).
public struct ChordLayout: Sendable, Equatable {
    public enum Side: Sendable, Equatable {
        /// Left of an up stem, right of a down stem: where a single note's head goes.
        case normal
        /// The other side of the stem, for the upper (stem up) or lower (stem down) note of a second.
        case flipped
    }

    public struct Head: Sendable, Equatable {
        public var position: Int
        /// The sign drawn in front of the head, if any (a natural sign only where a key signature needs one).
        public var sign: AccidentalSign?
        public var side: Side
        /// Accidental column, 0 nearest the heads; nil when there's no sign.
        public var accidentalColumn: Int?
        /// Index of this note in the array the layout was made from (for per-note colours).
        public var sourceIndex: Int
    }

    /// Minimum distance in staff positions for two accidentals to share a column.
    public static let accidentalClearance = 6

    public let stem: StemDirection
    /// Bottom to top. One head per position: repeated positions keep the first note given.
    public let heads: [Head]
    /// Ledger line positions needed by any head, bottom to top.
    public let ledgerLines: [Int]

    /// Notes with no key signature: each accidental is written as it is, naturals get no sign.
    public init(notes: [(position: Int, accidental: Accidental)]) {
        self.init(signs: notes.map { ($0.position, AccidentalSign($0.accidental)) })
    }

    /// Notes with the signs to write in front of them (from `KeySignature.sign(for:)` when there's a key).
    /// `stem` forces a direction, for notes under one beam.
    public init(signs notes: [(position: Int, sign: AccidentalSign?)], stem forced: StemDirection? = nil) {
        var seen = Set<Int>()
        var heads: [Head] = []
        for (index, note) in notes.enumerated() where seen.insert(note.position).inserted {
            heads.append(Head(position: note.position, sign: note.sign, side: .normal,
                              accidentalColumn: nil, sourceIndex: index))
        }
        heads.sort { $0.position < $1.position }

        let middle = (Clef.bottomLinePosition + Clef.topLinePosition) / 2
        let stem: StemDirection
        if let forced {
            stem = forced
        } else if let low = heads.first?.position, let high = heads.last?.position {
            stem = middle - low > high - middle ? .up : .down
        } else {
            stem = .up
        }

        // Seconds: walk away from the stem's start.
        let order = stem == .up ? Array(heads.indices) : heads.indices.reversed()
        var previous: Int?
        for i in order {
            if let p = previous, abs(heads[i].position - heads[p].position) == 1, heads[p].side == .normal {
                heads[i].side = .flipped
            }
            previous = i
        }

        // Accidental columns, top down.
        var columns: [[Int]] = []
        for i in heads.indices.reversed() where heads[i].sign != nil {
            let position = heads[i].position
            let column = columns.firstIndex { taken in
                taken.allSatisfy { abs($0 - position) >= Self.accidentalClearance }
            } ?? columns.count
            if column == columns.count { columns.append([]) }
            columns[column].append(position)
            heads[i].accidentalColumn = column
        }

        self.stem = stem
        self.heads = heads
        self.ledgerLines = Set(heads.flatMap { Clef.ledgerLines(forStaffPosition: $0.position) }).sorted()
    }

    /// Number of accidental columns used.
    public var accidentalColumnCount: Int {
        (heads.compactMap(\.accidentalColumn).max() ?? -1) + 1
    }

    public var hasFlippedHeads: Bool { heads.contains { $0.side == .flipped } }

    /// The head where the stem starts (furthest from its tip) and the one nearest its tip.
    public var stemStart: Head? { stem == .up ? heads.first : heads.last }
    public var stemEnd: Head? { stem == .up ? heads.last : heads.first }
}
