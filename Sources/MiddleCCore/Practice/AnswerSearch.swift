/// Finding an answer after missing it: the question stays, the first miss says where to look, and the second shows the keys.
/// The miss itself is already in the statistics; nothing here is.
///
/// For answers that are over at the first miss, a single note or a chord. Notes in a row wait for the right one anyway.
public struct AnswerSearch<Item: QuizItem>: Sendable, Equatable {
    public let item: Item
    /// The keys of the last try, in order.
    public private(set) var lastTry: [Int]
    public private(set) var misses = 1
    public private(set) var isFound = false
    private var judge: AnswerJudge?
    private let startedAt: ContinuousClock.Instant

    /// Starts from the answer that missed.
    public init(after attempt: Quiz<Item>.Attempt) {
        item = attempt.item
        lastTry = attempt.playedNotes.map(Int.init)
        startedAt = attempt.answeredAt
    }

    /// Time to show which key it is?
    public var showsKey: Bool { misses > 1 && !isFound }

    /// Returns whether the event completed another try; look at `isFound` for how it went.
    public mutating func handle(_ event: NoteEvent, acceptAnyOctave: Bool) -> Bool {
        guard !isFound, event.timestamp > startedAt, event.isNoteOn || judge != nil else { return false }
        var judge = judge ?? AnswerJudge(item.expectation(acceptAnyOctave: acceptAnyOctave))
        let note = Int(event.midiNote)
        let outcome = event.isNoteOn ? judge.handle(noteOn: note) : judge.handle(noteOff: note)
        guard case .finished(let isCorrect) = outcome else {
            self.judge = judge
            return false
        }
        self.judge = nil
        lastTry = judge.played
        if isCorrect { isFound = true } else { misses += 1 }
        return true
    }

    /// The keys to mark: what was played once it's found, the answer after the second miss, and nothing before.
    public func markedKeys(acceptAnyOctave: Bool) -> [Int] {
        if isFound { return lastTry }
        guard showsKey else { return [] }
        if case .note(let target, anyOctave: true) = item.expectation(acceptAnyOctave: acceptAnyOctave) {
            return [NoteHint.nearest(target, to: lastTry.first ?? target)]
        }
        return item.answerKeys
    }
}

/// Looking for a note in Note Identification.
public typealias NoteSearch = AnswerSearch<PracticeItem>

extension AnswerSearch where Item == PracticeItem {
    /// The last miss as it would be written, with the kind of sign the note itself has.
    public var missedPitch: SpelledPitch { NoteHint(item.pitch, played: lastTry[0]).playedPitch }

    /// "That was E3. This one is a step higher."
    public func hint(acceptAnyOctave: Bool, naming: OctaveNaming) -> String {
        let hint = NoteHint(item.pitch, played: lastTry[0], anyOctave: acceptAnyOctave)
        return showsKey ? hint.answer(naming) : hint.onTheStaff(naming)
    }
}

/// Where a note is, seen from the key played instead of it. Says what happened and where to look, never that it was wrong.
public struct NoteHint: Sendable, Equatable {
    public let target: SpelledPitch
    public let played: Int
    /// With any octave allowed, the nearest one is meant.
    public let anyOctave: Bool
    /// In a key or scale with flats, a black key is a flat, whatever the target is.
    private let usesFlats: Bool

    public init(_ target: SpelledPitch, played: Int, anyOctave: Bool = false, usesFlats: Bool = false) {
        var target = target
        if anyOctave { target.octave += (Self.nearest(target.midiNumber, to: played) - target.midiNumber) / 12 }
        self.target = target
        self.played = played
        self.anyOctave = anyOctave
        self.usesFlats = usesFlats || target.accidental == .flat
    }

    /// The same note in the octave nearest a key.
    public static func nearest(_ target: Int, to key: Int) -> Int {
        let offset = ((target - key) % 12 + 12) % 12
        return key + (offset <= 6 ? offset : offset - 12)
    }

    public var playedPitch: SpelledPitch { SpelledPitch(midi: played, preferring: usesFlats ? .flat : .sharp) }

    public enum Direction: Sendable, Equatable {
        /// Steps on the staff, from line to space or space to line; negative is lower.
        case steps(Int)
        /// The right name in another octave; positive when the note is higher.
        case octaves(Int)
        /// The right place on the staff, but another sign.
        case sign(Accidental)
    }

    private var away: Int { target.midiNumber - played }

    public var direction: Direction {
        if away.isMultiple(of: 12), away != 0 { return .octaves(away / 12) }
        let steps = target.diatonicIndex - playedPitch.diatonicIndex
        return steps == 0 ? .sign(target.accidental) : .steps(steps)
    }

    /// "a step higher", "3 steps lower", "an octave higher", "a half step lower".
    public var way: String {
        switch direction {
        case .steps(let steps): Self.count(steps, "a step", "steps")
        case .octaves(let octaves): Self.count(octaves, "an octave", "octaves")
        case .sign: Self.count(away, "a half step", "half steps")
        }
    }

    private static func count(_ amount: Int, _ one: String, _ many: String) -> String {
        "\(abs(amount) == 1 ? one : "\(abs(amount)) \(many)") \(amount > 0 ? "higher" : "lower")"
    }

    private func was(_ naming: OctaveNaming?) -> String {
        "That was \(naming.map { playedPitch.name($0) } ?? playedPitch.pitchClassName)."
    }

    // MARK: Wording. Without a naming, names have no octave.

    /// For a note that's written: "That was E3. This one is a step higher."
    public func onTheStaff(_ naming: OctaveNaming?) -> String {
        switch direction {
        case .steps: "\(was(naming)) This one is \(way)."
        case .octaves: "\(was(naming)) Right name: this one is \(way)."
        case .sign(.sharp): "\(was(naming)) Right place on the staff, and this one has a sharp."
        case .sign(.flat): "\(was(naming)) Right place on the staff, and this one has a flat."
        case .sign(.natural): "\(was(naming)) Right place on the staff, but this one has no sharp or flat."
        }
    }

    /// For a key to be found: "That was E. Look a step higher."
    public func onTheKeyboard(_ naming: OctaveNaming?) -> String {
        if case .octaves = direction { return "\(was(naming)) Right name: look \(way)." }
        return "\(was(naming)) Look \(way)."
    }

    /// For a note that's only heard: "That was E. Listen for a higher note." Not how far, as that's what the ear is for.
    public func byEar(_ naming: OctaveNaming?) -> String {
        if case .octaves = direction { return "\(was(naming)) Right name: listen \(way)." }
        return "\(was(naming)) Listen for a \(away > 0 ? "higher" : "lower") note."
    }

    /// "That was D3. This one is F3: its key is marked."
    public func answer(_ naming: OctaveNaming?) -> String {
        "\(was(naming)) This one is \(naming.map { target.name($0) } ?? target.pitchClassName): its key is marked."
    }
}

/// Which notes of a chord were there already.
public struct ChordHint: Sendable, Equatable {
    public let target: [SpelledPitch]
    public let played: [Int]
    public let matching: ChordMatching

    public init(_ target: [SpelledPitch], played: [Int], matching: ChordMatching) {
        self.target = target
        self.played = Array(Set(played)).sorted()
        self.matching = matching
    }

    private var isExact: Bool { matching == .exactKeys }
    private func same(_ pitch: SpelledPitch, _ key: Int) -> Bool { AnswerJudge.matches(key, pitch.midiNumber, anyOctave: !isExact) }

    private func name(_ key: Int, _ naming: OctaveNaming) -> String {
        let pitch = target.first { same($0, key) }.map { NoteHint($0, played: key, anyOctave: !isExact).target }
            ?? SpelledPitch(midi: key, preferring: target.contains { $0.accidental == .flat } ? .flat : .sharp)
        return isExact ? pitch.name(naming) : pitch.pitchClassName
    }

    /// Every name once: a chord can have the same note in two octaves.
    private func names(_ keys: [Int], _ naming: OctaveNaming) -> [String] {
        keys.reduce(into: []) { names, key in
            let name = name(key, naming)
            if !names.contains(name) { names.append(name) }
        }
    }

    private static func list(_ names: [String]) -> String {
        names.count < 2 ? names.joined() : "\(names.dropLast().joined(separator: ", ")) and \(names.last!)"
    }

    /// "That was C E♭ G (Cm)."
    public func was(_ naming: OctaveNaming) -> String {
        let all = names(played, naming).joined(separator: " ")
        if !isExact, case .chord(let chord, _) = ChordAnalyzer.analyze(Set(played.compactMap(UInt8.init(exactly:)))) {
            return "That was \(all) (\(chord.symbol))."
        }
        return "That was \(all)."
    }

    /// `saysWhere` also tells which way to go from a single note that's off; not for playing by ear.
    public func text(_ naming: OctaveNaming, saysWhere: Bool) -> String {
        let fitting = played.filter { key in target.contains { same($0, key) } }
        let extra = played.filter { !fitting.contains($0) }
        let missing = target.filter { pitch in !played.contains { same(pitch, $0) } }
        let fits = names(fitting, naming), others = names(extra, naming)
        let rest: String
        switch (others.count, missing.count) {
        case (0, 0): rest = "Those are the notes: now with \(target[0].pitchClassName) lowest."
        case (0, 1): rest = "\(fits.count == 1 ? "That fits" : "Those fit"), and one note is missing."
        case (0, let count): rest = "\(fits.count == 1 ? "That fits" : "Those fit"), and \(count) notes are missing."
        case (_, 0): rest = "Every note is there, and \(Self.list(others)) \(others.count == 1 ? "is" : "are") extra."
        case _ where fits.isEmpty: rest = "Its notes are all somewhere else."
        case (1, 1) where saysWhere:
            let hint = NoteHint(missing[0], played: extra[0], anyOctave: !isExact)
            rest = "\(Self.list(fits)) \(fits.count == 1 ? "fits" : "fit"). From \(others[0]), look \(hint.way)."
        default:
            rest = "\(Self.list(fits)) \(fits.count == 1 ? "fits" : "fit"), \(Self.list(others)) \(others.count == 1 ? "doesn’t" : "don’t")."
        }
        return "\(was(naming)) \(rest)"
    }

    /// Once the keys are marked.
    public func answer(_ naming: OctaveNaming) -> String { "\(was(naming)) The keys are marked." }
}

/// A try that wasn't it, to be put into words by the kind of item.
public struct Miss: Sendable, Equatable {
    /// The keys played. For notes in a row, the last one.
    public var notes: [Int]
    /// How many times in a row it's been missed. From the second on, the answer is marked.
    public var count: Int
    /// How many notes of a row came before this one.
    public var position: Int
    public var anyOctave: Bool
    public var naming: OctaveNaming

    public init(notes: [Int], count: Int, position: Int = 0, anyOctave: Bool = false, naming: OctaveNaming = .scientific) {
        self.notes = notes
        self.count = count
        self.position = position
        self.anyOctave = anyOctave
        self.naming = naming
    }

    var isShown: Bool { count > 1 }
    var key: Int { notes.last ?? 0 }
}

/// Items that can say where to look after a miss.
public protocol HintingItem: QuizItem {
    func hint(_ miss: Miss) -> String
    /// For notes in a row: which one was being looked for. Defaults to how many are done.
    func position(in judge: AnswerJudge) -> Int
}

extension HintingItem {
    public func position(in judge: AnswerJudge) -> Int { judge.progress }

    /// Whether a miss ends the answer, so that there's something to go on looking for.
    public var isSearchable: Bool {
        switch expectation(acceptAnyOctave: false) {
        case .note, .chord: true
        case .sequence, .groups, .run, .pitchClasses, .chords: false
        }
    }
}

extension GeographyItem: HintingItem {
    public func hint(_ miss: Miss) -> String {
        let hint = NoteHint(pitch, played: miss.key, anyOctave: miss.anyOctave), naming = miss.anyOctave ? nil : miss.naming
        return miss.isShown ? hint.answer(naming) : hint.onTheKeyboard(naming)
    }
}

extension PlayBackItem: HintingItem {
    public func hint(_ miss: Miss) -> String {
        if isTogether {
            let hint = ChordHint(answerPitches, played: miss.notes, matching: .pitchClasses)
            return miss.isShown ? hint.answer(miss.naming) : hint.text(miss.naming, saysWhere: false)
        }
        let anyOctave = switch expectation(acceptAnyOctave: miss.anyOctave) {
        case .note(_, let anyOctave), .sequence(_, let anyOctave): anyOctave
        default: false
        }
        let hint = NoteHint(answerPitches[min(miss.position, notes.count - 1)], played: miss.key, anyOctave: anyOctave)
        let naming = anyOctave ? nil : miss.naming
        return miss.isShown ? hint.answer(naming) : hint.byEar(naming)
    }

    private var answerPitches: [SpelledPitch] {
        if case .chord(let quality) = sound {
            let chord = SpelledChord(root: PitchName(letter: pitch.letter, accidental: pitch.accidental), quality: quality)
            if let voicing = ChordItem.voicing(chord, inversion: 0, rootOctave: pitch.octave) { return voicing }
        }
        return notes.map { SpelledPitch(midi: $0) }
    }
}

extension IntervalItem: HintingItem {
    public func hint(_ miss: Miss) -> String {
        if presentation == .harmonic {
            let hint = ChordHint([lower, upper], played: miss.notes, matching: .exactKeys)
            return miss.isShown ? hint.answer(miss.naming) : hint.text(miss.naming, saysWhere: true)
        }
        let hint = NoteHint(notes[min(miss.position, 1)], played: miss.key)
        return miss.isShown ? hint.answer(miss.naming) : hint.onTheStaff(miss.naming)
    }
}

private func usesFlats(_ pitches: [SpelledPitch]) -> Bool { pitches.contains { $0.accidental == .flat } }

extension ScaleItem: HintingItem {
    public func hint(_ miss: Miss) -> String {
        guard answerMode == .ascending else { return "\(SpelledPitch(midi: miss.key, preferring: usesFlats(pitches) ? .flat : .sharp).pitchClassName) isn’t in \(scale.name)." }
        let hint = NoteHint(pitches[min(miss.position, pitches.count - 1)], played: miss.key, anyOctave: true, usesFlats: usesFlats(pitches))
        return miss.isShown ? hint.answer(nil) : hint.onTheKeyboard(nil)
    }
}

extension ScaleRunItem: HintingItem {
    public func hint(_ miss: Miss) -> String {
        // Which octave it's in was up to the player.
        let position = min(miss.position, pitches.count - 1)
        if let above = writtenAbove, case let (lower, upper) = (pitches[position], above[writtenIndices[position]]), miss.isShown {
            return "Next are \(lower.pitchClassName) and \(upper.pitchClassName) together."
        }
        let hint = NoteHint(pitches[position], played: miss.key, anyOctave: true, usesFlats: usesFlats(pitches))
        return miss.isShown ? hint.answer(nil) : hint.onTheStaff(nil)
    }
}

extension ChordItem: HintingItem {
    public func hint(_ miss: Miss) -> String {
        guard case .chord(_, let matching) = expectation(acceptAnyOctave: true) else { return "" }
        let hint = ChordHint(pitches, played: miss.notes, matching: matching)
        return miss.isShown ? hint.answer(miss.naming) : hint.text(miss.naming, saysWhere: true)
    }
}

extension KeySignatureItem: HintingItem {
    public func hint(_ miss: Miss) -> String {
        let hint = NoteHint(pitch, played: miss.key, anyOctave: !octaveMatters, usesFlats: key.fifths < 0), naming = octaveMatters ? miss.naming : nil
        if miss.isShown { return hint.answer(naming) }
        let was = "That was \(naming.map { hint.playedPitch.name($0) } ?? hint.playedPitch.pitchClassName)."
        switch task {
        case .read:
            // The place is right, so it's the signature that was missed.
            if case .sign = hint.direction { return "\(was) Right place on the staff: check \(pitch.letter.name) in the key signature." }
            return hint.onTheStaff(naming)
        case .name(.minor): return "\(was) A minor key is three half steps below the major key with the same signature."
        case .name(.major): return "\(was) \(majorRule)"
        }
    }

    private var majorRule: String {
        switch key.fifths {
        case 0: "Nothing is sharp or flat: which major scale uses only white keys?"
        case 1...: "The key is a half step above the last sharp."
        case -1: "One flat has no second-to-last, so it’s the one to know by heart."
        default: "The key is the second-to-last flat."
        }
    }
}

extension PhraseItem: HintingItem {
    /// With both hands, the note nearest the key that slipped.
    public func position(in judge: AnswerJudge) -> Int { nextIndex(played: judge.played) ?? 0 }

    public func hint(_ miss: Miss) -> String {
        let hint = NoteHint(pitches[min(miss.position, pitches.count - 1)], played: miss.key, usesFlats: key.fifths < 0)
        return miss.isShown ? hint.answer(miss.naming) : hint.onTheStaff(miss.naming)
    }
}

extension PadLayout {
    /// "That was the snare. The clap is one row up." From the pad hit to the nearest one for the piece.
    public func hint(for piece: DrumPiece, hit: DrumPiece, isShown: Bool) -> String {
        let was = "That was the \(hit.title.lowercased())."
        if isShown { return "\(was) The \(piece.title.lowercased())’s pad is marked." }
        guard let from = pad(for: hit) else { return "\(was) Try another pad." }
        let ways = pads.indices.filter { pads[$0].piece == piece }.map { pad in
            (rows: pad / Self.columns - from / Self.columns, columns: pad % Self.columns - from % Self.columns)
        }
        guard let way = ways.min(by: { abs($0.rows) + abs($0.columns) < abs($1.rows) + abs($1.columns) }) else { return was }
        let vertical = way.rows == 0 ? nil : way.rows > 0 ? "up" : "down"
        let horizontal = way.columns == 0 ? nil : way.columns > 0 ? "to the right" : "to the left"
        return "\(was) Look further \([vertical, horizontal].compactMap { $0 }.joined(separator: " and "))."
    }
}

extension Quiz.Attempt {
    /// For notes in a row, where every one was found in the end: "2 slips".
    public var slips: String { "\(mistakes) \(mistakes == 1 ? "slip" : "slips")" }
}
