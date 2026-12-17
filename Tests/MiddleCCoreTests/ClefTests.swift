import Testing
@testable import MiddleCCore

private func p(_ text: String) -> SpelledPitch { SpelledPitch(text)! }

@Suite("Staff position")
struct StaffPositionTests {
    @Test("Treble: lines E G B D F, spaces F A C E", arguments: [
        ("E4", 0), ("F4", 1), ("G4", 2), ("A4", 3), ("B4", 4), ("C5", 5), ("D5", 6), ("E5", 7), ("F5", 8),
        ("D4", -1), ("C4", -2), ("A3", -4), ("G5", 9), ("A5", 10), ("C6", 12),
    ])
    func treble(name: String, position: Int) {
        #expect(Clef.treble.staffPosition(of: p(name)) == position)
    }

    @Test("Bass: lines G B D F A, spaces A C E G", arguments: [
        ("G2", 0), ("A2", 1), ("B2", 2), ("C3", 3), ("D3", 4), ("E3", 5), ("F3", 6), ("G3", 7), ("A3", 8),
        ("F2", -1), ("E2", -2), ("C2", -4), ("B3", 9), ("C4", 10), ("E4", 12),
    ])
    func bass(name: String, position: Int) {
        #expect(Clef.bass.staffPosition(of: p(name)) == position)
    }

    @Test("Position comes from the spelling, not the MIDI number")
    func spellingNotMIDI() {
        // Same key, different positions
        #expect(Clef.treble.staffPosition(of: p("C#4")) == -2)
        #expect(Clef.treble.staffPosition(of: p("Db4")) == -1)
        // Same MIDI 60, different positions
        #expect(Clef.treble.staffPosition(of: p("B#3")) == -3)
        #expect(Clef.treble.staffPosition(of: p("C4")) == -2)
    }

    @Test("pitch(atStaffPosition:) inverts staffPosition", arguments: Clef.allCases)
    func inverse(clef: Clef) {
        for position in -8...16 {
            #expect(clef.staffPosition(of: clef.pitch(atStaffPosition: position)) == position)
        }
    }
}

@Suite("Ledger lines")
struct LedgerLineTests {
    @Test("Treble", arguments: [
        ("E4", []), ("F5", []), ("D4", []), ("G5", []),
        ("C4", [-2]), ("B3", [-2]), ("A3", [-2, -4]), ("G3", [-2, -4]),
        ("A5", [10]), ("B5", [10]), ("C6", [10, 12]),
    ] as [(String, [Int])])
    func treble(name: String, lines: [Int]) {
        #expect(Clef.treble.ledgerLines(for: p(name)) == lines)
    }

    @Test("Bass: middle C sits on one ledger line above", arguments: [
        ("G2", []), ("A3", []), ("F2", []), ("B3", []),
        ("C4", [10]), ("E4", [10, 12]), ("E2", [-2]), ("C2", [-2, -4]),
    ] as [(String, [Int])])
    func bass(name: String, lines: [Int]) {
        #expect(Clef.bass.ledgerLines(for: p(name)) == lines)
    }

    @Test("Accidentals don't change ledger lines")
    func accidentals() {
        #expect(Clef.treble.ledgerLines(for: p("C#4")) == [-2])
        #expect(Clef.treble.ledgerLines(for: p("Db4")) == [])
    }

    @Test("Every ledger line is outside the staff and on a line position")
    func invariants() {
        for position in -12...20 {
            for line in Clef.ledgerLines(forStaffPosition: position) {
                #expect(line % 2 == 0)
                #expect(line < Clef.bottomLinePosition || line > Clef.topLinePosition)
            }
        }
    }
}

@Suite("Ranges")
struct NoteRangeTests {
    @Test("Presets", arguments: [
        (Clef.treble, RangePreset.staffOnly, "E4", "F5"),
        (.treble, .oneLedgerLine, "C4", "A5"),
        (.treble, .twoLedgerLines, "A3", "C6"),
        (.bass, .staffOnly, "G2", "A3"),
        (.bass, .oneLedgerLine, "E2", "C4"),
        (.bass, .twoLedgerLines, "C2", "E4"),
    ])
    func presets(clef: Clef, preset: RangePreset, low: String, high: String) {
        #expect(preset.range(for: clef) == NoteRange(low: p(low), high: p(high)))
    }

    @Test func customHasNoPresetRange() {
        #expect(RangePreset.custom.range(for: .treble) == nil)
    }

    @Test("Naturals only")
    func naturals() {
        let range = NoteRange(low: p("E4"), high: p("F5"))
        #expect(range.pitches(includeAccidentals: false).map(\.id) == ["E4", "F4", "G4", "A4", "B4", "C5", "D5", "E5", "F5"])
    }

    @Test("Accidentals: both spellings of black keys, rare spellings excluded by default")
    func accidentals() {
        let range = NoteRange(low: p("C4"), high: p("F4"))
        #expect(range.pitches(includeAccidentals: true).map(\.id) ==
                ["C4", "C#4", "Db4", "D4", "D#4", "Eb4", "E4", "F4", "F#4"])
        #expect(range.pitches(includeAccidentals: true, includeRareSpellings: true).count == 12)
    }

    @Test("Bounds are normalised: naturals, low before high")
    func normalised() {
        let range = NoteRange(low: p("F#5"), high: p("Eb4"))
        #expect(range.low == p("E4"))
        #expect(range.high == p("F5"))
        #expect(range.contains(p("Fb4")))
        #expect(!range.contains(p("D#4")))
    }
}
