/// Finding a note after missing it in Note Identification: the note stays, the first miss says which way to look, and the
/// second shows the key. The miss itself is already in the statistics; nothing here is.
public struct NoteSearch: Sendable, Equatable {
    public let item: PracticeItem
    /// The last key that wasn't it.
    public private(set) var lastMiss: Int
    public private(set) var misses = 1
    public private(set) var isFound = false
    private let startedAt: ContinuousClock.Instant

    /// Starts from the answer that missed.
    public init(after attempt: QuizSession.Attempt) {
        item = attempt.item
        lastMiss = Int(attempt.played)
        startedAt = attempt.answeredAt
    }

    /// Time to show which key it is?
    public var showsKey: Bool { misses > 1 && !isFound }

    /// Returns whether the event was another try; look at `isFound` for how it went.
    public mutating func handle(_ event: NoteEvent, acceptAnyOctave: Bool) -> Bool {
        guard !isFound, event.isNoteOn, event.timestamp > startedAt else { return false }
        if AnswerMatcher.isCorrect(played: event.midiNote, target: item.pitch, acceptAnyOctave: acceptAnyOctave) {
            isFound = true
        } else {
            lastMiss = Int(event.midiNote)
            misses += 1
        }
        return true
    }

    /// The last miss as it would be written, with the kind of sign the note itself has.
    public var missedPitch: SpelledPitch {
        SpelledPitch(midi: lastMiss, preferring: item.pitch.accidental == .flat ? .flat : .sharp)
    }

    /// Where the note is, seen from the last miss.
    public enum Direction: Sendable, Equatable {
        /// Steps on the staff, from line to space or space to line; negative is lower.
        case steps(Int)
        /// The right name in another octave; positive when the note is higher.
        case octaves(Int)
        /// The right place on the staff, but another sign.
        case sign(Accidental)
    }

    public func direction(acceptAnyOctave: Bool) -> Direction {
        var target = item.pitch
        let away = target.midiNumber - lastMiss
        if acceptAnyOctave {
            // The nearest one will do.
            target.octave -= Int((Double(away) / 12).rounded())
        } else if away.isMultiple(of: 12), away != 0 {
            return .octaves(away / 12)
        }
        let steps = target.diatonicIndex - missedPitch.diatonicIndex
        return steps == 0 ? .sign(target.accidental) : .steps(steps)
    }

    /// "That was E3. This one is a step higher."
    public func hint(acceptAnyOctave: Bool, naming: OctaveNaming) -> String {
        let was = "That was \(missedPitch.name(naming))."
        if showsKey { return "\(was) This one is \(item.pitch.name(naming)): its key is marked." }
        switch direction(acceptAnyOctave: acceptAnyOctave) {
        case .steps(let steps):
            let count = abs(steps) == 1 ? "a step" : "\(abs(steps)) steps"
            return "\(was) This one is \(count) \(steps > 0 ? "higher" : "lower")."
        case .octaves(let octaves):
            let count = abs(octaves) == 1 ? "an octave" : "\(abs(octaves)) octaves"
            return "\(was) Right name: this one is \(count) \(octaves > 0 ? "higher" : "lower")."
        case .sign(.sharp): return "\(was) Right place on the staff, and this one has a sharp."
        case .sign(.flat): return "\(was) Right place on the staff, and this one has a flat."
        case .sign(.natural): return "\(was) Right place on the staff, but this one has no sharp or flat."
        }
    }
}
