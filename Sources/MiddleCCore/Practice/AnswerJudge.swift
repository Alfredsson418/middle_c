/// What an exercise expects to be played.
public enum ExpectedAnswer: Sendable, Equatable {
    /// One key; the first note-on is the answer. With `anyOctave`, any key with the same pitch class counts.
    case note(Int, anyOctave: Bool)
    /// Several keys together. Judged when every key is released, or as soon as exactly the right notes are
    /// held, so a slightly rolled chord counts and a correct one doesn't wait for the release.
    case chord(Set<Int>, matching: ChordMatching)
    /// Keys in order. A wrong note is flagged and the sequence carries on from the same position.
    case sequence([Int], anyOctave: Bool)
    /// Groups of exact keys in order; the keys of a group in any order. A wrong key is flagged and the group stays.
    case groups([[Int]])
    /// Like `sequence`, starting in any octave and staying in it.
    case run([Int])
    /// Pitch classes (0…11) in any order, each once.
    case pitchClasses(Set<Int>)
    /// Chords in order, as pitch classes: any voicing, together or one note at a time. A key outside the chord is flagged and
    /// the chord stays. Keys held over from the chord before count too.
    case chords([Set<Int>])
}

/// How a chord answer is compared with the target.
public enum ChordMatching: Sendable, Equatable {
    /// The exact keys.
    case exactKeys
    /// The same pitch classes, any voicing or octave.
    case pitchClasses
    /// The same pitch classes, with this pitch class lowest (an inversion asked for).
    case pitchClassesWithBass(Int)
}

/// Judges one answer from a stream of note events, for any `ExpectedAnswer`. Pure state machine: feed it
/// events, read the outcome.
public struct AnswerJudge: Sendable, Equatable {
    public enum Outcome: Sendable, Equatable {
        /// Nothing decided yet.
        case pending
        /// A step of a sequence or set: this note was right or wrong; more to play.
        case step(note: Int, correct: Bool)
        /// The answer is complete.
        case finished(correct: Bool)
    }

    public let expectation: ExpectedAnswer
    /// Every note-on, in order.
    public private(set) var played: [Int] = []
    /// Wrong notes in a sequence or set.
    public private(set) var mistakes = 0
    /// Wrong notes since the last right one, in a sequence or set.
    public private(set) var missesInARow = 0
    /// Position in a sequence, or how many set members were found.
    public private(set) var progress = 0
    /// Where in a sequence something else was played.
    public private(set) var missedAt: Set<Int> = []
    public private(set) var isFinished = false
    private var held: Set<Int> = []
    /// How far from the written octave a run is played.
    private var octaveOffset = 0
    private var found: Set<Int> = []

    public init(_ expectation: ExpectedAnswer) {
        self.expectation = expectation
    }

    public mutating func handle(noteOn note: Int) -> Outcome {
        guard !isFinished else { return .pending }
        let mistakesBefore = mistakes, progressBefore = progress
        defer {
            missesInARow = mistakes > mistakesBefore ? missesInARow + 1 : 0
            if mistakes > mistakesBefore { missedAt.insert(progressBefore) }
        }
        played.append(note)
        held.insert(note)
        switch expectation {
        case .note(let target, let anyOctave):
            return finish(correct: Self.matches(note, target, anyOctave: anyOctave))

        case .chord(let target, let matching):
            // Done early only when everything played so far is exactly right (a slip, even one let go of,
            // counts); anything else waits for the release.
            if Self.chordMatches(Set(played), target: target, matching: matching) { return finish(correct: true) }
            return .pending

        case .sequence(let notes, let anyOctave):
            let correct = Self.matches(note, notes[progress], anyOctave: anyOctave)
            if correct { progress += 1 } else { mistakes += 1 }
            if progress == notes.count { return finish(correct: mistakes == 0) }
            return .step(note: note, correct: correct)

        case .groups(let groups):
            if found.contains(note) { return .pending }
            let correct = groups[progress].contains(note)
            if correct { found.insert(note) } else { mistakes += 1 }
            if found == Set(groups[progress]) {
                progress += 1
                found = []
            }
            if progress == groups.count { return finish(correct: mistakes == 0) }
            return .step(note: note, correct: correct)

        case .run(let notes):
            let correct = progress == 0 ? Self.matches(note, notes[0], anyOctave: true) : note == notes[progress] + octaveOffset
            if progress == 0, correct { octaveOffset = note - notes[0] }
            if correct { progress += 1 } else { mistakes += 1 }
            if progress == notes.count { return finish(correct: mistakes == 0) }
            return .step(note: note, correct: correct)

        case .chords(let chords):
            let pc = Self.pitchClass(note), chord = chords[progress], last = progress > 0 ? chords[progress - 1] : nil
            guard chord.contains(pc) else {
                // A note doubled a moment after the chord was complete still belongs to that one.
                if let last, last.contains(pc), held.contains(where: { $0 != note && last.contains(Self.pitchClass($0)) }) { return .pending }
                mistakes += 1
                return .step(note: note, correct: false)
            }
            found.insert(pc)
            // The same chord again has to be played again.
            let heldOver = last == chord ? [] : Set(held.map(Self.pitchClass))
            if chord.isSubset(of: found.union(heldOver)) {
                progress += 1
                found = []
            }
            if progress == chords.count { return finish(correct: mistakes == 0) }
            return .step(note: note, correct: true)

        case .pitchClasses(let classes):
            let pc = Self.pitchClass(note)
            if found.contains(pc) { return .pending }
            let correct = classes.contains(pc)
            if correct {
                found.insert(pc)
                progress = found.count
            } else {
                mistakes += 1
            }
            if found == classes { return finish(correct: mistakes == 0) }
            return .step(note: note, correct: correct)
        }
    }

    public mutating func handle(noteOff note: Int) -> Outcome {
        held.remove(note)
        guard !isFinished, held.isEmpty, case .chord(let target, let matching) = expectation, !played.isEmpty else {
            return .pending
        }
        // Everything released: judge everything that was played.
        return finish(correct: Self.chordMatches(Set(played), target: target, matching: matching))
    }

    /// The keys that would be right now, for answers with an order. In any octave, the one nearest the last key played.
    public var nextKeys: [Int] {
        guard !isFinished else { return [] }
        switch expectation {
        case .sequence(let notes, let anyOctave):
            return [anyOctave ? NoteHint.nearest(notes[progress], to: played.last ?? notes[progress]) : notes[progress]]
        case .run(let notes):
            return [progress == 0 ? NoteHint.nearest(notes[0], to: played.last ?? notes[0]) : notes[progress] + octaveOffset]
        case .groups(let groups): return groups[progress].filter { !found.contains($0) }
        case .note, .chord, .pitchClasses, .chords: return []
        }
    }

    private mutating func finish(correct: Bool) -> Outcome {
        isFinished = true
        return .finished(correct: correct)
    }

    // MARK: Matching

    static func pitchClass(_ note: Int) -> Int { ((note % 12) + 12) % 12 }

    static func matches(_ played: Int, _ target: Int, anyOctave: Bool) -> Bool {
        anyOctave ? pitchClass(played) == pitchClass(target) : played == target
    }

    static func chordMatches(_ notes: Set<Int>, target: Set<Int>, matching: ChordMatching) -> Bool {
        switch matching {
        case .exactKeys:
            return notes == target
        case .pitchClasses:
            return Set(notes.map(pitchClass)) == Set(target.map(pitchClass))
        case .pitchClassesWithBass(let bass):
            guard let lowest = notes.min() else { return false }
            return pitchClass(lowest) == bass && Set(notes.map(pitchClass)) == Set(target.map(pitchClass))
        }
    }
}
