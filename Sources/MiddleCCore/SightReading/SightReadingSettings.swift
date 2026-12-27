/// Sight-Reading Phrases' own settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct SightReadingSettings: Codable, Sendable, Equatable {
    /// Bass by default: that's the clef being learned.
    public var clef: Clef = .bass

    public init() {}

    private enum CodingKeys: String, CodingKey { case clef }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        clef = (try? c.decodeIfPresent(Clef.self, forKey: .clef)) ?? SightReadingSettings().clef
    }
}

/// Phrases draw on two other modes' choices: Note Identification's range for the clef, and the signatures chosen in
/// Key Signatures (C major is always among them).
extension PracticeSettings {
    /// Note Identification's range, or the default one if a custom range is too narrow for a melody.
    public var phraseRange: NoteRange {
        let clef = sightReading.clef
        let range = range(for: clef)
        return range.naturals.count >= PhraseGenerator.minimumRangeSize ? range : RangeSetting.default(for: clef).resolved(for: clef)
    }

    /// A new phrase in one of the chosen keys, picked like any other item: keys that go badly come up more.
    public func nextPhrase(stats: StatsBook, excluding previous: PhraseItem?,
                           using rng: inout some RandomNumberGenerator) -> PhraseItem? {
        let keys = keySignatures.signatures.map { PhraseKey(clef: sightReading.clef, key: $0) }
        guard let choice = WeightedSelector().select(from: keys, stats: stats, excluding: nil, using: &rng) else { return nil }
        return PhraseGenerator(clef: choice.clef, key: choice.key, range: phraseRange)
            .phrase(stats: stats, excluding: previous, using: &rng)
    }

    /// Whether a phrase on screen still matches the settings after a change.
    public func allows(_ phrase: PhraseItem) -> Bool {
        phrase.clef == sightReading.clef && keySignatures.signatures.contains(phrase.key)
            && phrase.pitches.allSatisfy(phraseRange.contains)
    }
}

/// A clef and key to choose between, sharing its stats with the phrases in it.
private struct PhraseKey: QuizItem {
    var clef: Clef
    var key: KeySignature

    var pitch: SpelledPitch { key.majorTonic.pitch(octave: 4) }
    var statsKey: String { PhraseItem.statsKey(clef: clef, key: key) }
}
