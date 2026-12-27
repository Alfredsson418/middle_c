/// How long phrases are.
public enum PhraseLength: String, CaseIterable, Codable, Sendable {
    case short, long, mixed

    public var notes: ClosedRange<Int> {
        switch self {
        case .short: 4...5
        case .long: 6...8
        case .mixed: PhraseGenerator.allowedLengths
        }
    }

    /// "Short (4–5 notes)".
    public var title: String {
        let name = switch self {
        case .short: "Short"
        case .long: "Long"
        case .mixed: "Mixed"
        }
        return "\(name) (\(notes.lowerBound)–\(notes.upperBound) notes)"
    }
}

/// Sight-Reading Phrases' own settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct SightReadingSettings: Codable, Sendable, Equatable {
    /// Bass by default: that's the clef being learned.
    public var clef: Clef = .bass
    public var length: PhraseLength = .mixed
    /// Note values to read as well; nil for notes without a rhythm.
    public var rhythm: RhythmLevel?
    public var tempo = TempoSettings()

    /// Sixteenths are for Rhythm Reading: with pitches to read too, they'd be too much.
    public static let rhythmChoices: [RhythmLevel] = [.quarters, .eighths, .offbeats]

    public init() {}

    private enum CodingKeys: String, CodingKey { case clef, length, rhythm, tempo }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = SightReadingSettings()
        clef = (try? c.decodeIfPresent(Clef.self, forKey: .clef)) ?? d.clef
        length = (try? c.decodeIfPresent(PhraseLength.self, forKey: .length)) ?? d.length
        rhythm = (try? c.decodeIfPresent(RhythmLevel.self, forKey: .rhythm)).flatMap { $0 }
            .flatMap { Self.rhythmChoices.contains($0) ? $0 : nil }
        tempo = (try? c.decodeIfPresent(TempoSettings.self, forKey: .tempo)) ?? d.tempo
    }
}

/// Phrases draw on two other modes' choices: Note Identification's range for the clef, and the signatures chosen in
/// Key Signatures (C major is always among them).
extension PracticeSettings {
    /// Note Identification's range, or the default one if a custom range is too narrow for a melody.
    public var phraseRange: NoteRange {
        let clef = sightReading.clef
        return phraseRangeIsTooNarrow ? RangeSetting.default(for: clef).resolved(for: clef) : range(for: clef)
    }

    /// Note Identification's custom range has too few notes for a melody, so phrases use the default one.
    public var phraseRangeIsTooNarrow: Bool {
        range(for: sightReading.clef).naturals.count < PhraseGenerator.minimumRangeSize
    }

    /// A new phrase in one of the chosen keys, picked like any other item: keys that go badly come up more.
    public func nextPhrase(stats: StatsBook, excluding previous: PhraseItem?,
                           using rng: inout some RandomNumberGenerator) -> PhraseItem? {
        let keys = keySignatures.signatures.map { PhraseKey(clef: sightReading.clef, key: $0) }
        guard let choice = WeightedSelector().select(from: keys, stats: stats, excluding: nil, using: &rng) else { return nil }
        var phrase = PhraseGenerator(clef: choice.clef, key: choice.key, range: phraseRange, lengths: sightReading.length.notes)
            .phrase(stats: stats, excluding: previous, using: &rng)
        if let level = sightReading.rhythm, let count = phrase?.pitches.count {
            phrase?.rhythm = RhythmGenerator.melodyRhythm(level: level, noteCount: count, stats: stats, using: &rng)
        }
        return phrase
    }

    /// Whether a phrase on screen still matches the settings after a change.
    public func allows(_ phrase: PhraseItem) -> Bool {
        phrase.clef == sightReading.clef && keySignatures.signatures.contains(phrase.key)
            && sightReading.length.notes.contains(phrase.pitches.count) && phrase.pitches.allSatisfy(phraseRange.contains)
            && (phrase.rhythm == nil) == (sightReading.rhythm == nil)
            && (phrase.rhythm?.placed ?? []).allSatisfy { sightReading.rhythm?.figures.contains($0.figure) == true }
    }
}

/// A clef and key to choose between, sharing its stats with the phrases in it.
private struct PhraseKey: QuizItem {
    var clef: Clef
    var key: KeySignature

    var pitch: SpelledPitch { key.majorTonic.pitch(octave: 4) }
    var statsKey: String { PhraseItem.statsKey(clef: clef, key: key) }
}
