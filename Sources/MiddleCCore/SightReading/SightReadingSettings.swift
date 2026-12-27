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
    /// Both hands play on both staves, whatever the clef.
    public var hands: PhraseHands = .one
    public var length: PhraseLength = .mixed
    /// Note values to read as well; nil for notes without a rhythm.
    public var rhythm: RhythmLevel?
    public var tempo = TempoSettings()

    /// Sixteenths are for Rhythm Reading: with pitches to read too, they'd be too much.
    public static let rhythmChoices: [RhythmLevel] = [.quarters, .eighths, .offbeats]

    /// Two staves can't be read together without note values, so there the simplest ones are the least.
    public var writtenRhythm: RhythmLevel? { rhythm ?? (hands == .one ? nil : .quarters) }

    /// What `allows` a phrase on screen, and what is practised.
    public var clefs: [Clef] { hands == .one ? [clef] : [.treble, .bass] }

    public init() {}

    private enum CodingKeys: String, CodingKey { case clef, hands, length, rhythm, tempo }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = SightReadingSettings()
        clef = (try? c.decodeIfPresent(Clef.self, forKey: .clef)) ?? d.clef
        hands = (try? c.decodeIfPresent(PhraseHands.self, forKey: .hands)) ?? d.hands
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
    public var phraseRange: NoteRange { phraseRange(for: sightReading.clef) }

    public func phraseRange(for clef: Clef) -> NoteRange {
        isTooNarrow(clef) ? RangeSetting.default(for: clef).resolved(for: clef) : range(for: clef)
    }

    /// Note Identification's custom range has too few notes for a melody, so phrases use the default one.
    public var phraseRangeIsTooNarrow: Bool { sightReading.clefs.contains(where: isTooNarrow) }

    private func isTooNarrow(_ clef: Clef) -> Bool { range(for: clef).naturals.count < PhraseGenerator.minimumRangeSize }

    /// A new phrase in one of the chosen keys, picked like any other item: keys that go badly come up more.
    public func nextPhrase(stats: StatsBook, excluding previous: PhraseItem?,
                           using rng: inout some RandomNumberGenerator) -> PhraseItem? {
        let keys = keySignatures.signatures.map { PhraseKey(clef: sightReading.clef, hands: sightReading.hands, key: $0) }
        guard let choice = WeightedSelector().select(from: keys, stats: stats, excluding: nil, using: &rng) else { return nil }
        guard choice.hands == .one else {
            let generator = HandsGenerator(hands: choice.hands, key: choice.key, treble: phraseRange(for: .treble), bass: phraseRange(for: .bass),
                                           lengths: sightReading.length.notes, level: sightReading.writtenRhythm ?? .quarters)
            for _ in 0..<5 {
                if let phrase = generator.phrase(stats: stats, using: &rng), phrase != previous { return phrase }
            }
            return generator.phrase(stats: stats, using: &rng)
        }
        var phrase = PhraseGenerator(clef: choice.clef, key: choice.key, range: phraseRange, lengths: sightReading.length.notes)
            .phrase(stats: stats, excluding: previous, using: &rng)
        if let level = sightReading.rhythm, let count = phrase?.pitches.count {
            let rhythm = RhythmGenerator.melodyRhythm(level: level, noteCount: count, stats: stats, using: &rng)
            phrase = phrase.map { PhraseItem(clef: $0.clef, key: $0.key, pitches: $0.pitches, rhythm: rhythm) }
        }
        return phrase
    }

    /// Whether a phrase on screen still matches the settings after a change.
    public func allows(_ phrase: PhraseItem) -> Bool {
        let level = sightReading.writtenRhythm
        // Written pauses in a steady rhythm are part of every level.
        guard phrase.hands == sightReading.hands, keySignatures.signatures.contains(phrase.key),
              (phrase.score == nil) == (level == nil), phrase.figures.allSatisfy({ level?.figures.contains($0) == true }) else { return false }
        let lengths = sightReading.length.notes
        switch phrase.hands {
        case .one:
            return phrase.clef == sightReading.clef && lengths.contains(phrase.pitches.count) && phrase.pitches.allSatisfy(phraseRange.contains)
        case .turns, .together:
            let parts = [Clef.treble, .bass].enumerated().map { staff, clef in
                (clef: clef, pitches: zip(phrase.pitches, phrase.staves).filter { $0.1 == staff }.map(\.0))
            }
            let melodies = phrase.hands == .turns ? parts : [parts.max { $0.pitches.count < $1.pitches.count }!]
            return melodies.allSatisfy { lengths.contains($0.pitches.count) }
                && parts.allSatisfy { $0.pitches.allSatisfy(phraseRange(for: $0.clef).contains) }
        }
    }
}

/// A clef and key to choose between, sharing its stats with the phrases in it.
private struct PhraseKey: QuizItem {
    var clef: Clef
    var hands: PhraseHands
    var key: KeySignature

    var pitch: SpelledPitch { key.majorTonic.pitch(octave: 4) }
    var statsKey: String { hands == .one ? PhraseItem.statsKey(clef: clef, key: key) : PhraseItem.statsKey(hands: hands, key: key) }
}
