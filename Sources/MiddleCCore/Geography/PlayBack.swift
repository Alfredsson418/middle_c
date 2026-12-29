/// What Play It Back plays: one skill at a time.
public enum PlayBackExercise: String, CaseIterable, Codable, Sendable {
    case note, interval, chord, melody

    public var title: String {
        switch self {
        case .note: "Notes"
        case .interval: "Intervals"
        case .chord: "Chords"
        case .melody: "Melodies"
        }
    }
}

public enum PlayBackDirection: String, CaseIterable, Codable, Sendable {
    case up, down
}

/// Play It Back: something is played, and you find it on the keyboard by ear.
///
/// Items are sounding notes, not spellings (you can't hear whether it was C♯ or D♭), so black keys are
/// spelled with sharps. Stats are kept for what's to be heard, not where it was played: `playBack:C#` (any octave) or
/// `playBack:C#4` (exact key) for a note, `playBack:interval-7-up` (semitones), `playBack:chord-minor`, and
/// `playBack:melody-4` (notes).
public struct PlayBackItem: QuizItem {
    public enum Sound: Hashable, Sendable {
        case note
        /// Up or down to a second note this many semitones away.
        case interval(semitones: Int, PlayBackDirection)
        case chord(ChordQuality)
        /// The whole melody, first note included.
        case melody([Int])
    }

    /// The note, or the first one: an interval's starting note, a chord's root.
    public var pitch: SpelledPitch
    public var octaveMatters: Bool
    public var sound: Sound

    public init(midi: Int, octaveMatters: Bool, sound: Sound = .note) {
        pitch = SpelledPitch(midi: midi)
        self.octaveMatters = octaveMatters
        self.sound = sound
    }

    public static let statsPrefix = "playBack:"

    public static func intervalKey(_ semitones: Int, _ direction: PlayBackDirection) -> String {
        "\(statsPrefix)interval-\(semitones)-\(direction.rawValue)"
    }

    public static func chordKey(_ quality: ChordQuality) -> String { "\(statsPrefix)chord-\(quality.rawValue)" }

    public static func melodyKey(_ length: Int) -> String { "\(statsPrefix)melody-\(length)" }

    public var statsKey: String {
        switch sound {
        case .note: Self.statsPrefix + (octaveMatters ? pitch.id : "\(pitch.letter.name)\(pitch.accidental.ascii)")
        case .interval(let semitones, let direction): Self.intervalKey(semitones, direction)
        case .chord(let quality): Self.chordKey(quality)
        case .melody(let notes): Self.melodyKey(notes.count)
        }
    }

    /// Every key that sounds, in order (a chord's from the root up).
    public var notes: [Int] {
        let first = pitch.midiNumber
        switch sound {
        case .note: return [first]
        case .interval(let semitones, let direction): return [first, direction == .up ? first + semitones : first - semitones]
        case .chord(let quality): return quality.template.tones.map { first + $0.semitones }
        case .melody(let notes): return notes
        }
    }

    public var isTogether: Bool {
        if case .chord = sound { true } else { false }
    }

    /// The first key is shown for intervals and chords: hearing the distance is the exercise, not finding where it starts.
    public var givenNote: Int? {
        switch sound {
        case .interval, .chord: pitch.midiNumber
        case .note, .melody: nil
        }
    }

    public var answerKeys: [Int] { notes }

    public var timedNoteCount: Int { isTogether ? 1 : notes.count }

    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        switch sound {
        case .note: .note(pitch.midiNumber, anyOctave: acceptAnyOctave)
        // The first key is given, so the second has one place.
        case .interval: .sequence(notes, anyOctave: false)
        case .chord: .chord(Set(notes), matching: .pitchClasses)
        case .melody: .sequence(notes, anyOctave: acceptAnyOctave)
        }
    }

    /// "C♯", "Perfect 5th up", "F minor", "C E G".
    public func name(_ naming: OctaveNaming) -> String {
        switch sound {
        case .note: octaveMatters ? pitch.name(naming) : pitch.pitchClassName
        case .interval(let semitones, let direction): "\(Self.intervalName(semitones)) \(direction.rawValue)"
        case .chord(let quality): "\(pitch.pitchClassName) \(quality.title)"
        case .melody(let notes): notes.map { SpelledPitch(midi: $0).pitchClassName }.joined(separator: " ")
        }
    }

    /// By ear an interval is its semitones: "major 3rd" for 4, "tritone" for 6.
    public static func intervalName(_ semitones: Int) -> String {
        let names = ["unison", "minor 2nd", "major 2nd", "minor 3rd", "major 3rd", "perfect 4th", "tritone", "perfect 5th", "minor 6th",
                     "major 6th", "minor 7th", "major 7th", "octave"]
        return names.indices.contains(semitones) ? names[semitones] : "\(semitones) semitones"
    }

    /// The reference played first: the C at or below the first note, so a lone note is always heard upward from C (or as a
    /// unison, for C itself).
    public var referenceMIDI: Int {
        pitch.midiNumber - ((pitch.midiNumber % 12) + 12) % 12
    }

    /// Intervals and chords start on a note you're shown, which is reference enough.
    public var usesReference: Bool { givenNote == nil }
}

/// Play It Back's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct PlayBackSettings: Codable, Sendable, Equatable {
    public var exercise: PlayBackExercise = .note
    /// Intervals asked, in semitones. The ones easiest to tell apart by default.
    public var intervals: Set<Int> = [2, 4, 5, 7]
    public var directions: Set<PlayBackDirection> = [.up]
    public var chordQualities: Set<ChordQuality> = [.major, .minor]
    /// How many notes melodies have.
    public var melodyLengths: Set<Int> = [3]
    /// Any octave by default: hearing *which* note is the skill; the octave comes later.
    public var octaveMode: OctaveMode = .any
    /// White keys only by default: with a C reference, that's hearing degrees of C major.
    public var includeBlackKeys = false
    /// Play the octave's C before each note. Without it, naming a lone note takes absolute pitch.
    public var playReference = true
    /// Scientific octaves the notes come from, inclusive. Default: the octave above middle C.
    public var lowestOctave = 4
    public var highestOctave = 4

    public static let octaveChoices = 1...7
    public static let intervalChoices = 1...12
    public static let melodyLengthChoices = 3...6
    static let piano = 21...108

    public init() {}

    public var octaves: ClosedRange<Int> {
        min(lowestOctave, highestOctave)...max(lowestOctave, highestOctave)
    }

    /// Everything that can be asked, except melodies, which are made up as you go.
    public func candidates() -> [PlayBackItem] {
        switch exercise {
        case .note: noteItems()
        case .interval:
            noteItems().flatMap { start in
                intervals.sorted().flatMap { semitones in
                    PlayBackDirection.allCases.filter(directions.contains).map { start.with(.interval(semitones: semitones, $0)) }
                }
            }.filter(Self.fits)
        case .chord:
            noteItems().flatMap { root in
                ChordQuality.allCases.filter(chordQualities.contains).map { root.with(.chord($0)) }
            }.filter(Self.fits)
        case .melody: []
        }
    }

    /// The stats keys these settings can ask for.
    public var statsKeys: Set<String> {
        exercise == .melody ? Set(melodyLengths.map(PlayBackItem.melodyKey)) : Set(candidates().map(\.statsKey))
    }

    public func next(stats: StatsBook, excluding previous: PlayBackItem?, using rng: inout some RandomNumberGenerator) -> PlayBackItem? {
        guard exercise == .melody else {
            return WeightedSelector().select(from: candidates(), stats: stats, excluding: previous, using: &rng)
        }
        // Lengths that go badly come up more.
        let lengths = melodyLengths.sorted().map { PlayBackItem(midi: 60, octaveMatters: false, sound: .melody(Array(repeating: 60, count: $0))) }
        guard let length = WeightedSelector().select(from: lengths, stats: stats, excluding: nil, using: &rng)?.notes.count else { return nil }
        for _ in 0..<20 {
            let melody = melody(length: length, using: &rng)
            if melody != previous { return melody }
        }
        return nil
    }

    public func allows(_ item: PlayBackItem) -> Bool {
        guard case .melody(let notes) = item.sound else { return candidates().contains(item) }
        return exercise == .melody && melodyLengths.contains(notes.count) && item.octaveMatters == (octaveMode == .given)
            && octaves.contains(item.pitch.octave)
    }

    /// White keys within an octave of C, starting on a note of the C major chord. Mostly steps, now and then a 3rd or a 4th,
    /// and never the same note twice in a row, so there's always a move to hear.
    func melody(length: Int, using rng: inout some RandomNumberGenerator) -> PlayBackItem {
        let scale = [0, 2, 4, 5, 7, 9, 11, 12]
        let tonic = (octaves.randomElement(using: &rng)! + 1) * 12
        var degree = [0, 2, 4].randomElement(using: &rng)!
        var degrees = [degree]
        while degrees.count < length {
            let moves = [-3, -2, -1, -1, -1, 1, 1, 1, 2, 3].filter { scale.indices.contains(degree + $0) }
            degree += moves.randomElement(using: &rng)!
            degrees.append(degree)
        }
        let notes = degrees.map { tonic + scale[$0] }
        return PlayBackItem(midi: notes[0], octaveMatters: octaveMode == .given, sound: .melody(notes))
    }

    private static func fits(_ item: PlayBackItem) -> Bool { item.notes.allSatisfy(piano.contains) }

    private func noteItems() -> [PlayBackItem] {
        var items: [PlayBackItem] = []
        for octave in octaves {
            for offset in 0..<12 {
                let midi = (octave + 1) * 12 + offset
                guard Self.piano.contains(midi) else { continue }
                let item = PlayBackItem(midi: midi, octaveMatters: octaveMode == .given)
                // With any octave, C4 and C5 share a stats key but stay separate items, so the sound varies
                // across the chosen octaves.
                if includeBlackKeys || item.pitch.accidental == .natural {
                    items.append(item)
                }
            }
        }
        return items
    }

    private enum CodingKeys: String, CodingKey {
        case exercise, intervals, directions, chordQualities, melodyLengths
        case octaveMode, includeBlackKeys, playReference, lowestOctave, highestOctave
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = PlayBackSettings()
        exercise = (try? c.decodeIfPresent(PlayBackExercise.self, forKey: .exercise)) ?? d.exercise
        let intervals = (try? c.decodeIfPresent(Set<Int>.self, forKey: .intervals))?.filter(Self.intervalChoices.contains)
        self.intervals = intervals.flatMap { $0.isEmpty ? nil : $0 } ?? d.intervals
        let directions = (try? c.decodeIfPresent([String].self, forKey: .directions))?.compactMap(PlayBackDirection.init(rawValue:))
        self.directions = directions.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.directions
        let qualities = (try? c.decodeIfPresent([String].self, forKey: .chordQualities))?.compactMap(ChordQuality.init(rawValue:))
        chordQualities = qualities.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.chordQualities
        let lengths = (try? c.decodeIfPresent(Set<Int>.self, forKey: .melodyLengths))?.filter(Self.melodyLengthChoices.contains)
        melodyLengths = lengths.flatMap { $0.isEmpty ? nil : $0 } ?? d.melodyLengths
        octaveMode = (try? c.decodeIfPresent(OctaveMode.self, forKey: .octaveMode)) ?? d.octaveMode
        includeBlackKeys = try c.decodeIfPresent(Bool.self, forKey: .includeBlackKeys) ?? d.includeBlackKeys
        playReference = try c.decodeIfPresent(Bool.self, forKey: .playReference) ?? d.playReference
        lowestOctave = (try c.decodeIfPresent(Int.self, forKey: .lowestOctave) ?? d.lowestOctave).clamped(to: Self.octaveChoices)
        highestOctave = (try c.decodeIfPresent(Int.self, forKey: .highestOctave) ?? d.highestOctave).clamped(to: Self.octaveChoices)
    }
}

private extension PlayBackItem {
    func with(_ sound: Sound) -> PlayBackItem {
        var item = self
        item.sound = sound
        // Where it's played makes no difference to what's asked.
        item.octaveMatters = false
        return item
    }
}
