/// Makes up short melodies to sight-read, in one clef, major key and range.
///
/// Every phrase is built around a *focus* note, chosen by `WeightedSelector` from Note Identification's stats, so
/// each note in range keeps coming up and weak ones come up more. The rest is a random walk that prefers steps,
/// then 3rds, then the odd 4th, leaning towards weak notes, within a few rules that make it a melody:
///
/// - it starts on a note of the key's triad and ends on the tonic (on another triad note if the range has no tonic);
/// - no note is played twice in a row, and two notes don't alternate (A B A B);
/// - no leap is a tritone (F to B in C major);
/// - after a 4th it steps back the other way.
///
/// The walk backtracks, so it finds a phrase that keeps the rules whenever there is one.
public struct PhraseGenerator: Sendable {
    public let clef: Clef
    public let key: KeySignature
    public let range: NoteRange
    /// How many notes a phrase has, chosen evenly.
    public let lengths: ClosedRange<Int>

    public static let allowedLengths = 4...8
    /// Fewer notes than this (a 5th) leave no room for a melody.
    public static let minimumRangeSize = 5

    /// How likely each move is, by size in staff positions: a step, a 3rd, a 4th.
    private static let moveWeights = [1: 1.0, 2: 0.25, 3: 0.08]
    private static let largestMove = 3

    /// `lengths` is limited to `allowedLengths`.
    public init(clef: Clef, key: KeySignature, range: NoteRange, lengths: ClosedRange<Int> = allowedLengths) {
        self.clef = clef
        self.key = key
        self.range = range
        self.lengths = lengths.clamped(to: Self.allowedLengths)
    }

    /// Every note a phrase can use, low to high.
    public var pitches: [SpelledPitch] {
        range.naturals.map { SpelledPitch($0.letter, key.accidental(for: $0.letter), octave: $0.octave) }
    }

    /// A new phrase, different from `previous`. Nil if the range has fewer than `minimumRangeSize` notes.
    public func phrase(stats: StatsBook, excluding previous: PhraseItem? = nil,
                       using rng: inout some RandomNumberGenerator) -> PhraseItem? {
        let items = pitches.map { PracticeItem(pitch: $0, clef: clef) }
        guard items.count >= Self.minimumRangeSize else { return nil }
        let selector = WeightedSelector()
        let weights = selector.weights(for: items, stats: stats, excluding: nil)

        var result: PhraseItem?
        for _ in 0..<10 {
            guard let focus = selector.select(from: items, stats: stats, excluding: nil, using: &rng),
                  let index = items.firstIndex(of: focus) else { return nil }
            result = phrase(focus: index, noteWeights: weights, using: &rng) ?? result
            if let result, result != previous { return result }
        }
        return result
    }

    /// A phrase that includes the note at `focus` (an index into `pitches`). A short phrase may not reach a focus
    /// at the edge of the range and get home again, so longer ones are tried next.
    func phrase(focus: Int, noteWeights: [Double], using rng: inout some RandomNumberGenerator) -> PhraseItem? {
        let pitches = self.pitches
        let length = Int.random(in: lengths, using: &rng)
        let others = lengths.filter { $0 > length } + lengths.filter { $0 < length }.reversed()
        for length in [length] + others {
            var walk = Walk(pitches: pitches, key: key, noteWeights: noteWeights, focus: focus, length: length)
            if walk.run(using: &rng) {
                return PhraseItem(clef: clef, key: key, pitches: walk.path.map { pitches[$0] })
            }
        }
        return nil
    }

    /// One search for a phrase of a given length. Notes are indices into `pitches`, so a move's size is a
    /// difference in staff positions.
    private struct Walk {
        let midi: [Int]
        let noteWeights: [Double]
        let focus: Int
        let length: Int
        let starts: [Int]
        let ends: [Int]
        var path: [Int] = []

        init(pitches: [SpelledPitch], key: KeySignature, noteWeights: [Double], focus: Int, length: Int) {
            midi = pitches.map(\.midiNumber)
            self.noteWeights = noteWeights
            self.focus = focus
            self.length = length
            let tonic = key.majorTonic.letter.rawValue
            let degrees = pitches.map { ($0.letter.rawValue - tonic + 7) % 7 }
            starts = degrees.indices.filter { [0, 2, 4].contains(degrees[$0]) }
            let tonics = degrees.indices.filter { degrees[$0] == 0 }
            ends = tonics.isEmpty ? starts : tonics
        }

        mutating func run(using rng: inout some RandomNumberGenerator) -> Bool {
            extend(with: starts.map { ($0, noteWeights[$0]) }, using: &rng)
        }

        /// Tries the options in a random order, likelier ones first, until one leads to a whole phrase.
        private mutating func extend(with options: [(note: Int, weight: Double)],
                                     using rng: inout some RandomNumberGenerator) -> Bool {
            var options = options.filter { canFinish(from: $0.note) }
            while !options.isEmpty {
                let next = options.remove(at: Self.pick(options.map(\.weight), using: &rng)).note
                path.append(next)
                if path.count == length || extend(with: moves(), using: &rng) { return true }
                path.removeLast()
            }
            return false
        }

        /// Where the melody may go from its last note.
        private func moves() -> [(note: Int, weight: Double)] {
            let last = path[path.count - 1]
            let arrival = path.count > 1 ? last - path[path.count - 2] : 0
            return (-largestMove...largestMove).compactMap { move in
                let note = last + move
                guard let moveWeight = moveWeights[abs(move)], midi.indices.contains(note) else { return nil }
                if abs(midi[note] - midi[last]) == 6 { return nil }
                if abs(arrival) == largestMove && move != -arrival.signum() { return nil }
                if path.count >= 3 && note == path[path.count - 2] && last == path[path.count - 3] { return nil }
                return (note, moveWeight * noteWeights[note])
            }
        }

        /// Whether the notes left after `note` could cover the distance to the focus (if still to come) and an
        /// ending. Rules out hopeless branches early.
        private func canFinish(from note: Int) -> Bool {
            let reach = (length - path.count - 1) * largestMove
            let home = { (start: Int) in ends.map { abs($0 - start) }.min() ?? .max }
            if note == focus || path.contains(focus) { return home(note) <= reach }
            return abs(note - focus) + home(focus) <= reach
        }

        private static func pick(_ weights: [Double], using rng: inout some RandomNumberGenerator) -> Int {
            var pick = Double.random(in: 0..<weights.reduce(0, +), using: &rng)
            for (index, weight) in weights.enumerated() {
                if pick < weight { return index }
                pick -= weight
            }
            return weights.count - 1
        }
    }
}
