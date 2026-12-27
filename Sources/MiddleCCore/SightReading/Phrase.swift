/// Sight-Reading Phrases: a short melody in one clef and key, played in order at the written pitch.
/// Stats are keyed per clef and signature, written as its major key: `sightReading:bass-G`.
public struct PhraseItem: QuizItem {
    public var clef: Clef
    public var key: KeySignature
    /// The notes in order, as the key makes them (F♯ in G major, with no sign drawn).
    public var pitches: [SpelledPitch]

    public static let statsPrefix = "sightReading:"

    public init(clef: Clef, key: KeySignature, pitches: [SpelledPitch]) {
        precondition(!pitches.isEmpty, "a phrase needs notes")
        self.clef = clef
        self.key = key
        self.pitches = pitches
    }

    public var pitch: SpelledPitch { pitches[0] }

    public var statsKey: String { Self.statsKey(clef: clef, key: key) }

    public static func statsKey(clef: Clef, key: KeySignature) -> String {
        "\(statsPrefix)\(clef.rawValue)-\(key.majorTonic.ascii)"
    }

    /// The written keys in the written octave, whatever `acceptAnyOctave` says: in another octave the melody's
    /// shape on the keyboard would be a different one.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        .sequence(pitches.map(\.midiNumber), anyOctave: false)
    }

    public var timedNoteCount: Int { pitches.count }

    /// How each note went, given every key played so far in order. A note stays `.missed` once a wrong key was
    /// played in its place, even after the right one follows; nil for notes not tried yet.
    public func marks(played: [Int]) -> [Mark?] {
        walk(played).marks
    }

    /// The note to play next (where the cursor is); nil once the phrase is finished.
    public func nextIndex(played: [Int]) -> Int? {
        let next = walk(played).next
        return next < pitches.count ? next : nil
    }

    private func walk(_ played: [Int]) -> (marks: [Mark?], next: Int) {
        var marks = [Mark?](repeating: nil, count: pitches.count)
        var next = 0
        for note in played where next < pitches.count {
            if note == pitches[next].midiNumber {
                marks[next] = marks[next] ?? .right
                next += 1
            } else {
                marks[next] = .missed
            }
        }
        return (marks, next)
    }

    public enum Mark: Sendable, Equatable { case right, missed }
}
