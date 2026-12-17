/// Decides whether a played MIDI note answers a target note.
///
/// Compares MIDI numbers, never spellings: playing the C♯ key for a written D♭ is correct.
public enum AnswerMatcher {
    public static func isCorrect(played: UInt8, target: SpelledPitch, acceptAnyOctave: Bool) -> Bool {
        let played = Int(played)
        let target = target.midiNumber
        if acceptAnyOctave {
            return ((played - target) % 12 + 12) % 12 == 0
        }
        return played == target
    }
}
