import Testing
@testable import MiddleCCore

private func p(_ text: String) -> SpelledPitch { SpelledPitch(text)! }

@Suite("Spelled pitch ↔ MIDI")
struct SpelledPitchTests {
    @Test("Reference pitches", arguments: [
        ("C4", 60), ("A4", 69), ("A0", 21), ("C8", 108), ("C-1", 0), ("G9", 127),
        ("C#4", 61), ("Db4", 61), ("F#3", 54), ("Bb2", 46),
    ])
    func midiNumbers(name: String, midi: Int) {
        #expect(p(name).midiNumber == midi)
    }

    @Test("Rare spellings keep the letter's octave", arguments: [
        ("B#3", 60), ("Cb4", 59), ("E#4", 65), ("Fb4", 64),
    ])
    func rareSpellings(name: String, midi: Int) {
        #expect(p(name).midiNumber == midi)
        #expect(p(name).isRareSpelling)
    }

    @Test("Usual spelling from MIDI round-trips across the piano", arguments: 21...108)
    func roundTrip(midi: Int) {
        let sharp = SpelledPitch(midi: midi, preferring: .sharp)
        let flat = SpelledPitch(midi: midi, preferring: .flat)
        #expect(sharp.midiNumber == midi)
        #expect(flat.midiNumber == midi)
        #expect(!sharp.isRareSpelling && !flat.isRareSpelling)
        #expect(sharp.accidental != .flat)
        #expect(flat.accidental != .sharp)
    }

    @Test func blackKeySpellings() {
        #expect(SpelledPitch(midi: 61, preferring: .sharp) == p("C#4"))
        #expect(SpelledPitch(midi: 61, preferring: .flat) == p("Db4"))
        #expect(SpelledPitch(midi: 70, preferring: .flat) == p("Bb4"))
        #expect(SpelledPitch(midi: 60, preferring: .flat) == p("C4"))  // white keys are always natural
    }

    @Test("All enharmonic spellings with one accidental")
    func enharmonics() {
        #expect(SpelledPitch.spellings(ofMIDI: 60) == [p("B#3"), p("C4")])
        #expect(SpelledPitch.spellings(ofMIDI: 61) == [p("C#4"), p("Db4")])
        #expect(SpelledPitch.spellings(ofMIDI: 64) == [p("E4"), p("Fb4")])
        #expect(SpelledPitch.spellings(ofMIDI: 67) == [p("G4")])
        #expect(SpelledPitch.spellings(ofMIDI: 59) == [p("B3"), p("Cb4")])
    }

    @Test("Octave naming: scientific vs Logic/Yamaha")
    func octaveNaming() {
        #expect(SpelledPitch.middleC.name(.scientific) == "C4")
        #expect(SpelledPitch.middleC.name(.yamaha) == "C3")
        #expect(p("A0").name(.yamaha) == "A-1")
        #expect(p("F#5").name(.scientific) == "F♯5")
        #expect(p("Eb2").name(.yamaha) == "E♭1")
    }

    @Test func stableID() {
        #expect(p("C♯4").id == "C#4")
        #expect(p("Bb3").id == "Bb3")
        #expect(SpelledPitch(p("Db4").id) == p("Db4"))
    }

    @Test("Parsing rejects junk", arguments: ["", "H4", "C", "C#", "4C", "Cx4"])
    func parseInvalid(text: String) {
        #expect(SpelledPitch(text) == nil)
    }

    @Test("Diatonic steps cross octave boundaries, including below octave 0")
    func diatonicOffsets() {
        #expect(p("B3").natural(offsetBy: 1) == p("C4"))
        #expect(p("C4").natural(offsetBy: -1) == p("B3"))
        #expect(p("E4").natural(offsetBy: 8) == p("F5"))
        #expect(p("C0").natural(offsetBy: -1) == p("B-1"))
    }

    @Test("Ordering is by sound, then by staff position")
    func ordering() {
        #expect(p("B3") < p("C4"))
        #expect(p("B#3") < p("C4"))
        #expect(p("C#4") < p("Db4"))
    }
}

@Suite("Answer matching")
struct AnswerMatcherTests {
    @Test("Exact pitch: enharmonics count, other octaves don't")
    func exact() {
        #expect(AnswerMatcher.isCorrect(played: 61, target: p("Db4"), acceptAnyOctave: false))
        #expect(AnswerMatcher.isCorrect(played: 60, target: p("B#3"), acceptAnyOctave: false))
        #expect(!AnswerMatcher.isCorrect(played: 72, target: p("C4"), acceptAnyOctave: false))
        #expect(!AnswerMatcher.isCorrect(played: 62, target: p("C4"), acceptAnyOctave: false))
    }

    @Test("Any octave: same pitch class anywhere")
    func anyOctave() {
        #expect(AnswerMatcher.isCorrect(played: 36, target: p("C4"), acceptAnyOctave: true))
        #expect(AnswerMatcher.isCorrect(played: 97, target: p("Db4"), acceptAnyOctave: true))
        #expect(!AnswerMatcher.isCorrect(played: 62, target: p("C4"), acceptAnyOctave: true))
    }
}
