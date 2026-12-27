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
}
