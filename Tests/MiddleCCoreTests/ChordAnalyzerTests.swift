import Testing
@testable import MiddleCCore

/// MIDI notes from names, e.g. notes("C4 E4 G4").
private func notes(_ text: String) -> Set<UInt8> {
    Set(text.split(separator: " ").map { UInt8(SpelledPitch(String($0))!.midiNumber) })
}

private func chord(_ text: String) -> (Chord, [Chord])? {
    if case .chord(let chord, let alternatives) = ChordAnalyzer.analyze(notes(text)) { return (chord, alternatives) }
    return nil
}

@Suite("Chord analysis")
struct ChordAnalyzerTests {
    @Test("Triads in root position", arguments: [
        ("C4 E4 G4", "C", "C major"),
        ("A3 C4 E4", "Am", "A minor"),
        ("B3 D4 F4", "B°", "B diminished"),
        ("C4 E4 G#4", "C+", "C augmented"),
        ("C4 D4 G4", "Csus2", "C suspended second"),
        ("C4 F4 G4", "Csus4", "C suspended fourth"),
    ])
    func triads(played: String, symbol: String, name: String) throws {
        let (best, _) = try #require(chord(played))
        #expect(best.symbol == symbol)
        #expect(best.name == name)
        #expect(best.inversion == "Root position")
    }

    @Test("Doublings and spread voicings don't matter")
    func voicing() throws {
        #expect(try #require(chord("C3 G3 E4 C5 G5")).0.symbol == "C")
    }

    @Test("Inversions: the bass note decides")
    func inversions() throws {
        let first = try #require(chord("E3 G3 C4")).0
        #expect(first.symbol == "C/E")
        #expect(first.inversion == "First inversion")
        let second = try #require(chord("G3 C4 E4")).0
        #expect(second.symbol == "C/G")
        #expect(second.inversion == "Second inversion")
        let third = try #require(chord("F3 G3 B3 D4")).0
        #expect(third.symbol == "G7/F")
        #expect(third.inversion == "Third inversion")
    }

    @Test("Sevenths, sixths and extensions", arguments: [
        ("G3 B3 D4 F4", "G7"),
        ("C4 E4 G4 B4", "Cmaj7"),
        ("D4 F4 A4 C5", "Dm7"),
        ("B3 D4 F4 A4", "Bm7♭5"),
        ("C4 E4 G4 D5", "Cadd9"),
        ("C4 E4 G4 B♭4 D5", "C9"),
        ("C4 E4 G4 A4 D5", "C6/9"),
    ])
    func extended(played: String, symbol: String) throws {
        #expect(try #require(chord(played)).0.symbol == symbol)
    }

    @Test("A seventh chord without its fifth is still recognised")
    func omittedFifth() throws {
        let best = try #require(chord("G3 B3 F4")).0
        #expect(best.symbol == "G7")
        #expect(best.omitsFifth)
        #expect(best.tones.map(\.description) == ["G", "B", "F"])
    }

    @Test("Ambiguous sets: the bass picks the reading, the other is an alternative")
    func ambiguous() throws {
        let (c6, cAlternatives) = try #require(chord("C4 E4 G4 A4"))
        #expect(c6.symbol == "C6")
        #expect(cAlternatives.map(\.symbol).contains("Am7/C"))
        let (am7, aAlternatives) = try #require(chord("A3 C4 E4 G4"))
        #expect(am7.symbol == "Am7")
        #expect(aAlternatives.map(\.symbol).contains("C6/A"))
    }

    @Test("Diminished seventh: symmetric, so the bass is the root; spelled with thirds")
    func diminishedSeventh() throws {
        let best = try #require(chord("C#4 E4 G4 Bb4")).0
        #expect(best.symbol == "C♯°7")
        #expect(best.tones.map(\.description) == ["C♯", "E", "G", "B♭"])
    }

    @Test("Spelling follows the chord, not the key pressed", arguments: [
        ("C#4 E4 G#4", "C♯m", ["C♯", "E", "G♯"]),
        ("Eb4 G4 Bb4", "E♭", ["E♭", "G", "B♭"]),
        ("F#4 A#4 C#5", "F♯", ["F♯", "A♯", "C♯"]),
        ("Ab3 C4 Eb4", "A♭", ["A♭", "C", "E♭"]),
        ("Bb3 Db4 F4", "B♭m", ["B♭", "D♭", "F"]),
    ])
    func spelling(played: String, symbol: String, tones: [String]) throws {
        let best = try #require(chord(played)).0
        #expect(best.symbol == symbol)
        #expect(best.tones.map(\.description) == tones)
    }

    @Test("Slash bass is spelled as the chord tone")
    func slashSpelling() throws {
        #expect(try #require(chord("Bb2 Eb4 G4")).0.symbol == "E♭/B♭")
    }
}

@Suite("Notes and intervals")
struct IntervalAnalysisTests {
    @Test func silence() {
        #expect(ChordAnalyzer.analyze([]) == .silence)
    }

    @Test func singleNote() {
        #expect(ChordAnalyzer.analyze([60]) == .note(.middleC))
    }

    @Test("Same note in several octaves")
    func octaves() {
        guard case .octaves(let name) = ChordAnalyzer.analyze([48, 60, 72]) else { Issue.record("not octaves"); return }
        #expect(name.description == "C")
    }

    @Test("Two pitch classes name the interval, from the lowest note", arguments: [
        ("C4 E4", "major third"),
        ("C4 Eb4", "minor third"),
        ("E4 C5", "minor sixth"),
        ("C4 F#4", "tritone"),
        ("C4 G5", "perfect fifth + octave"),
        ("C3 E5", "major third + 2 octaves"),
        ("C4 C5 G5", "perfect fifth + octave"),  // doubled root: still two pitch classes
    ])
    func intervals(played: String, name: String) {
        guard case .interval(let interval) = ChordAnalyzer.analyze(notes(played)) else {
            Issue.record("not an interval"); return
        }
        #expect(interval.name == name)
    }

    @Test("Clusters aren't forced into a chord name")
    func cluster() {
        guard case .unknown(let pitches) = ChordAnalyzer.analyze(notes("C4 C#4 D4")) else {
            Issue.record("expected unknown"); return
        }
        #expect(pitches.count == 3)
    }
}

@Suite("Held notes memory")
struct HeldNotesMemoryTests {
    @Test("Shows what's held; after release, keeps the full chord instead of its decay")
    func keepsChord() {
        var memory = HeldNotesMemory()
        memory.update([60])
        memory.update([60, 64])
        memory.update([60, 64, 67])
        #expect(memory.display.notes == [60, 64, 67])
        #expect(memory.display.isHeld)
        memory.update([64, 67])
        memory.update([67])
        memory.update([])
        #expect(memory.display.notes == [60, 64, 67])
        #expect(!memory.display.isHeld)
    }

    @Test("Moving to another chord without letting go replaces it")
    func legato() {
        var memory = HeldNotesMemory()
        memory.update([60, 64, 67])
        memory.update([60])
        memory.update([60, 65])
        memory.update([60, 65, 69])
        memory.update([])
        #expect(memory.display.notes == [60, 65, 69])
    }

    @Test("A new gesture starts fresh")
    func newGesture() {
        var memory = HeldNotesMemory()
        memory.update([60, 64, 67])
        memory.update([])
        memory.update([62])
        memory.update([])
        #expect(memory.display.notes == [62])
    }
}
