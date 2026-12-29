/// Which hands a phrase is for.
public enum PhraseHands: String, CaseIterable, Codable, Sendable {
    /// One clef.
    case one
    /// Both staves, one hand at a time.
    case turns
    /// Both staves, two parts at once.
    case together

    /// For the two with both staves.
    public var title: String {
        switch self {
        case .one: "One Hand"
        case .turns: "Taking Turns"
        case .together: "Together"
        }
    }
}

/// Sight-Reading Phrases: a short melody in a key, played in order at the written pitch, in one clef or on both staves.
/// Stats are keyed per clef (or the way the hands play) and signature, written as its major key: `sightReading:bass-G`,
/// `sightReading:turns-G`.
public struct PhraseItem: QuizItem {
    public var clef: Clef
    public var key: KeySignature
    /// The notes in order, as the key makes them (F♯ in G major, with no sign drawn).
    public var pitches: [SpelledPitch]
    /// One hand: the written rhythm, with a note for every pitch. Nil: notes without values, one per beat when there's a beat.
    public private(set) var rhythm: RhythmPattern?
    public private(set) var hands = PhraseHands.one
    /// The music as written, when it has a rhythm. With both hands, `pitches` are its notes in the order of its events.
    public private(set) var score: Score?
    /// The figures its rhythm is made of.
    public private(set) var figures: Set<RhythmFigure> = []

    public static let statsPrefix = "sightReading:"

    public init(clef: Clef, key: KeySignature, pitches: [SpelledPitch], rhythm: RhythmPattern? = nil) {
        precondition(!pitches.isEmpty, "a phrase needs notes")
        precondition(rhythm == nil || rhythm?.onsets.count == pitches.count, "a pitch for every note")
        self.clef = clef
        self.key = key
        self.pitches = pitches
        self.rhythm = rhythm
        score = rhythm.map { Score(clef: clef, key: key, pitches: pitches, rhythm: $0) }
        figures = Set((rhythm?.placed ?? []).map(\.figure))
    }

    /// For both hands, on a treble and a bass staff.
    public init(score: Score, hands: PhraseHands, figures: Set<RhythmFigure>) {
        precondition(hands != .one && score.clefs == [.treble, .bass], "both hands on a grand staff")
        self.init(clef: .treble, key: score.key, pitches: score.events.flatMap { $0.notes.map(\.pitch) })
        self.hands = hands
        self.score = score
        self.figures = figures
    }

    /// Indices into `pitches` of the notes that start together, in order.
    public var moments: [[Int]] {
        guard hands != .one, let score else { return pitches.indices.map { [$0] } }
        var moments: [(start: Int, notes: [Int])] = []
        var note = 0
        for event in score.events {
            for _ in event.notes {
                if moments.last?.start == event.start { moments[moments.count - 1].notes.append(note) } else { moments.append((event.start, [note])) }
                note += 1
            }
        }
        return moments.map(\.notes)
    }

    /// The staff of each note: 0 is the upper one, the right hand.
    public var staves: [Int] {
        guard hands != .one, let score else { return pitches.map { _ in 0 } }
        return score.events.flatMap { event in event.notes.map { _ in event.staff } }
    }

    /// What to play when there's a beat to keep.
    public var timedMoments: [KeyRun.Moment] {
        guard hands != .one, let score else { return zip(pattern.onsets, pitches).map { .init(beat: $0, notes: [$1.midiNumber]) } }
        let starts = Array(Set(score.events.filter { !$0.isRest }.map(\.start))).sorted()
        return zip(starts, moments).map { start, notes in .init(beat: Score.beat(atTick: start), notes: notes.map { pitches[$0].midiNumber }) }
    }

    /// "in the left hand", when all of these notes were in one of two hands.
    public func hand(ofNotes notes: [Int]) -> String? {
        let staves = Set(notes.map { self.staves[$0] })
        guard hands != .one, staves.count == 1, let staff = staves.first else { return nil }
        return staff == 0 ? "in the right hand" : "in the left hand"
    }

    /// What to play when there's a beat to keep.
    public var pattern: RhythmPattern { rhythm ?? .steady(noteCount: pitches.count) }

    public var pitch: SpelledPitch { pitches[0] }

    public var statsKey: String {
        hands == .one ? Self.statsKey(clef: clef, key: key) : Self.statsKey(hands: hands, key: key)
    }

    /// Both staves.
    public static func statsKey(hands: PhraseHands, key: KeySignature) -> String { "\(statsPrefix)\(hands.rawValue)-\(key.majorTonic.ascii)" }

    public static func statsKey(clef: Clef, key: KeySignature) -> String {
        "\(statsPrefix)\(clef.rawValue)-\(key.majorTonic.ascii)"
    }

    /// The written keys in the written octave, whatever `acceptAnyOctave` says: in another octave the melody's
    /// shape on the keyboard would be a different one.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        hands == .one ? .sequence(pitches.map(\.midiNumber), anyOctave: false)
            : .groups(moments.map { $0.map { pitches[$0].midiNumber } })
    }

    public var timedNoteCount: Int { pitches.count }

    /// How each note went, given every key played so far in order. A note stays `.missed` once a wrong key was
    /// played in its place, even after the right one follows; nil for notes not tried yet.
    public func marks(played: [Int]) -> [Mark?] {
        walk(played).marks
    }

    /// The note to play next (where the cursor is); nil once the phrase is finished.
    public func nextIndex(played: [Int]) -> Int? { walk(played).next }

    /// A wrong key is put down to the nearest note still to play at that moment, so with two hands it's clear which slipped.
    private func walk(_ played: [Int]) -> (marks: [Mark?], next: Int?) {
        let walk = Self.walk(played, moments: moments, keys: pitches.map(\.midiNumber))
        return (walk.marks, walk.open.first)
    }

    /// `moments` has the indices into `keys` of what starts together. `open` is what's still to play at the moment it got to.
    static func walk(_ played: [Int], moments: [[Int]], keys: [Int]) -> (marks: [Mark?], open: [Int]) {
        var marks = [Mark?](repeating: nil, count: keys.count)
        var current = 0
        var open = moments[0]
        for key in played where current < moments.count {
            if let note = open.first(where: { keys[$0] == key }) {
                marks[note] = marks[note] ?? .right
                open.removeAll { $0 == note }
                if open.isEmpty {
                    current += 1
                    open = current < moments.count ? moments[current] : []
                }
            } else if !moments[current].contains(where: { keys[$0] == key }),
                      let nearest = open.min(by: { abs(keys[$0] - key) < abs(keys[$1] - key) }) {
                marks[nearest] = .missed
            }
        }
        return (marks, open)
    }

    public enum Mark: Sendable, Equatable { case right, missed }
}
