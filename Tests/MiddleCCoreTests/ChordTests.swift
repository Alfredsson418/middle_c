import Foundation
import Testing
@testable import MiddleCCore

@Suite struct SpelledChordTests {
    private func chord(_ root: String, _ quality: ChordQuality) -> SpelledChord {
        SpelledChord(root: PitchName(root)!, quality: quality)
    }

    private func names(_ root: String, _ quality: ChordQuality) -> String {
        (chord(root, quality).notes ?? []).map(\.description).joined(separator: " ")
    }

    @Test func spellings() {
        #expect(names("C", .major) == "C E G")
        #expect(names("A", .minor) == "A C E")
        #expect(names("B", .diminished) == "B D F")
        #expect(names("C", .augmented) == "C E G♯")
        #expect(names("Ab", .minor) == "A♭ C♭ E♭")
        #expect(names("F#", .minor) == "F♯ A C♯")
        #expect(names("E", .augmented) == "E G♯ B♯")
        #expect(chord("B", .augmented).notes == nil)
    }

    @Test func seventhSpellings() {
        #expect(names("G", .dominant7) == "G B D F")
        #expect(names("C", .major7) == "C E G B")
        #expect(names("D", .minor7) == "D F A C")
        #expect(names("B", .halfDiminished7) == "B D F A")
        #expect(names("B", .diminished7) == "B D F A♭")
        #expect(names("Ab", .dominant7) == "A♭ C E♭ G♭")
        #expect(names("F#", .dominant7) == "F♯ A♯ C♯ E")
        #expect(names("D#", .diminished7) == "D♯ F♯ A C")
        #expect(chord("C", .diminished7).notes == nil)
        #expect(chord("F", .diminished7).notes == nil)
    }

    @Test func seventhSymbols() {
        #expect(ChordQuality.sevenths.map { chord("C", $0).symbol } == ["C7", "Cmaj7", "Cm7", "Cm7♭5", "C°7"])
        #expect(chord("B", .halfDiminished7).name == "B half-diminished seventh")
        #expect(ChordQuality.triads + ChordQuality.sevenths + ChordQuality.colourful == ChordQuality.allCases)
    }

    @Test("Suspended, added-note and ninth chords, with the 9th on top")
    func colourfulSpellings() {
        #expect(names("C", .suspended4) == "C F G" && names("C", .suspended2) == "C D G" && names("G", .dominant7Suspended4) == "G C D F")
        #expect(names("C", .major6) == "C E G A" && names("F", .minor6) == "F A♭ C D" && names("C", .added9) == "C E G D")
        #expect(names("C", .dominant9) == "C E G B♭ D" && names("F", .major9) == "F A C E G" && names("D", .minor9) == "D F A C E")
        #expect(names("A", .minorMajor7) == "A C E G♯" && names("G", .augmented7) == "G B D♯ F")
        #expect(ChordQuality.colourful.map { chord("C", $0).symbol }
            == ["Csus4", "Csus2", "C7sus4", "C6", "Cm6", "Cadd9", "C9", "Cmaj9", "Cm9", "Cm(maj7)", "C+7"])
        #expect(ChordItem.voicing(chord("C", .dominant9), inversion: 0, rootOctave: 4)?.map(\.id) == ["C4", "E4", "G4", "Bb4", "D5"])
        #expect(PlayBackItem(midi: 60, octaveMatters: false, sound: .chord(.added9)).notes == [60, 64, 67, 74])
        #expect(ChordItem(chord: chord("A", .minor7), presentation: .symbol, inversion: 1, rootOctave: 3)!.symbol == "Am7/C")
    }

    @Test func symbols() {
        #expect(chord("A", .minor).symbol == "Am")
        #expect(chord("Bb", .major).symbol == "B♭")
        #expect(chord("B", .diminished).symbol == "B°")
        #expect(chord("C", .augmented).symbol == "C+")
        #expect(chord("C", .augmented).name == "C augmented")
    }

    @Test("Twelve roots with black keys, each spellable", arguments: ChordQuality.allCases)
    func roots(_ quality: ChordQuality) {
        let roots = SpelledChord.roots(for: quality, blackKeys: true)
        #expect(Set(roots.map(\.pitchClass)).count == roots.count)
        #expect(roots.count == (quality == .diminished7 ? 10 : [.augmented, .augmented7].contains(quality) ? 11 : 12))
        for root in roots {
            let notes = SpelledChord(root: root, quality: quality).notes
            #expect(notes != nil, "\(root) \(quality)")
            let semitones = (notes ?? []).map { (($0.pitchClass - root.pitchClass) % 12 + 12) % 12 }
            #expect(semitones == quality.tones.map { $0.semitones % 12 }, "\(root) \(quality)")
        }
    }

    @Test func conventionalBlackKeyRoots() {
        let major = SpelledChord.roots(for: .major, blackKeys: true).dropFirst(7).map(\.description)
        #expect(major == ["D♭", "E♭", "G♭", "A♭", "B♭"])
        let minor = SpelledChord.roots(for: .minor, blackKeys: true).dropFirst(7).map(\.description)
        #expect(minor == ["C♯", "E♭", "F♯", "G♯", "B♭"])
        let dominant = SpelledChord.roots(for: .dominant7, blackKeys: true).dropFirst(7).map(\.description)
        #expect(dominant == ["D♭", "E♭", "F♯", "A♭", "B♭"])
        let diminished7 = SpelledChord.roots(for: .diminished7, blackKeys: true).map(\.description)
        #expect(diminished7 == ["D", "E", "G", "A", "B", "C♯", "D♯", "F♯", "G♯", "A♯"])
        #expect(SpelledChord.roots(for: .augmented, blackKeys: false).map(\.description) == ["C", "D", "E", "F", "G", "A"])
    }
}

@Suite struct ChordItemTests {
    private func chord(_ root: String, _ quality: ChordQuality) -> SpelledChord {
        SpelledChord(root: PitchName(root)!, quality: quality)
    }

    @Test func voicingsAndInversions() {
        let c = chord("C", .major)
        #expect(ChordItem.voicing(c, inversion: 0, rootOctave: 4)?.map(\.id) == ["C4", "E4", "G4"])
        #expect(ChordItem.voicing(c, inversion: 1, rootOctave: 4)?.map(\.id) == ["E4", "G4", "C5"])
        #expect(ChordItem.voicing(c, inversion: 2, rootOctave: 4)?.map(\.id) == ["G4", "C5", "E5"])
        #expect(ChordItem.voicing(chord("A", .minor), inversion: 0, rootOctave: 3)?.map(\.id) == ["A3", "C4", "E4"])
        #expect(ChordItem.voicing(chord("Ab", .minor), inversion: 0, rootOctave: 4)?.map(\.id) == ["Ab4", "Cb5", "Eb5"])
    }

    @Test func seventhInversions() {
        let g7 = chord("G", .dominant7)
        #expect(ChordItem.voicing(g7, inversion: 0, rootOctave: 4)?.map(\.id) == ["G4", "B4", "D5", "F5"])
        #expect(ChordItem.voicing(g7, inversion: 1, rootOctave: 3)?.map(\.id) == ["B3", "D4", "F4", "G4"])
        #expect(ChordItem.voicing(g7, inversion: 3, rootOctave: 3)?.map(\.id) == ["F4", "G4", "B4", "D5"])
        let slash = ChordItem(chord: g7, presentation: .symbol, inversion: 3, rootOctave: 3)!
        #expect(slash.symbol == "G7/F")
        #expect(slash.spokenName == "G dominant seventh, third inversion")
        #expect(slash.statsKey == "chords:G-dominant7-symbol")
        #expect(slash.expectation(acceptAnyOctave: false) == .chord([7, 11, 2, 5], matching: .pitchClassesWithBass(5)))
    }

    @Test("A seventh needs all four notes: the triad alone is wrong")
    func seventhNeedsTheSeventh() {
        let item = ChordItem(chord: chord("G", .dominant7), presentation: .symbol, rootOctave: 3)!
        var triad = AnswerJudge(item.expectation(acceptAnyOctave: false))
        for note in [55, 59, 62] { #expect(triad.handle(noteOn: note) == .pending) }
        _ = triad.handle(noteOff: 55)
        _ = triad.handle(noteOff: 59)
        #expect(triad.handle(noteOff: 62) == .finished(correct: false))
        var full = AnswerJudge(item.expectation(acceptAnyOctave: false))
        for note in [55, 59, 62] { _ = full.handle(noteOn: note) }
        #expect(full.handle(noteOn: 65) == .finished(correct: true))
    }

    @Test func symbolsAndExpectations() {
        let am = ChordItem(chord: chord("A", .minor), presentation: .symbol, rootOctave: 3)!
        #expect(am.symbol == "Am")
        #expect(am.expectation(acceptAnyOctave: false) == .chord([9, 0, 4], matching: .pitchClasses))
        #expect(am.statsKey == "chords:A-minor-symbol")
        let slash = ChordItem(chord: chord("C", .major), presentation: .symbol, inversion: 1, rootOctave: 4)!
        #expect(slash.symbol == "C/E")
        #expect(slash.expectation(acceptAnyOctave: false) == .chord([0, 4, 7], matching: .pitchClassesWithBass(4)))
        let written = ChordItem(chord: chord("C", .major), presentation: .staff, clef: .bass, rootOctave: 3)!
        #expect(written.expectation(acceptAnyOctave: false) == .chord([0, 4, 7], matching: .pitchClassesWithBass(0)))
        #expect(written.statsKey == "chords:C-major-staff")
        #expect(written.clef == .bass)
    }

    @Test func judgedOnReleaseInAnyVoicing() {
        var quiz = Quiz<ChordItem>()
        let start = ContinuousClock.now
        quiz.present(ChordItem(chord: chord("A", .minor), presentation: .symbol, rootOctave: 3)!, at: start)
        func event(_ kind: NoteEvent.Kind, _ note: UInt8) -> NoteEvent {
            NoteEvent(kind: kind, midiNote: note, velocity: 80, timestamp: start + .seconds(1), source: .debug)
        }
        // C E A, spread out: still A minor.
        #expect(quiz.handle(event(.on, 48), acceptAnyOctave: false) == nil)
        #expect(quiz.handle(event(.on, 64), acceptAnyOctave: false) == nil)
        let attempt = quiz.handle(event(.on, 69), acceptAnyOctave: false)
        #expect(attempt?.isCorrect == true)
    }
}

@Suite struct ChordSettingsTests {
    @Test func defaults() {
        let settings = ChordSettings()
        #expect(settings.chords.map(\.symbol) == ["C", "D", "E", "F", "G", "A", "B", "Cm", "Dm", "Em", "Fm", "Gm", "Am", "Bm"])
        let items = settings.candidates()
        #expect(items.contains { $0.presentation == .symbol } && items.contains { $0.presentation == .staff })
        #expect(items.allSatisfy { $0.inversion == 0 })
    }

    @Test func writtenChordsFitTheStaff() {
        var settings = ChordSettings()
        settings.qualities = Set(ChordQuality.allCases)
        settings.inversions = true
        settings.blackKeyRoots = true
        settings.clef = .grand
        let staff = settings.candidates().filter { $0.presentation == .staff }
        for item in staff {
            let clef = try! #require(item.clef)
            #expect(item.pitches.allSatisfy { ChordSettings.positions(for: item.chord.quality).contains(clef.staffPosition(of: $0)) })
        }
        // Every chord, inversion and clef gets at least one placement.
        let covered = Set(staff.map { "\($0.chord.symbol)-\($0.inversion)-\($0.clef!.rawValue)" })
        #expect(covered.count == settings.chords.reduce(0) { $0 + $1.quality.inversionCount } * 2)
    }

    @Test func symbolsSoundInTheMiddle() {
        var settings = ChordSettings()
        settings.presentations = [.symbol]
        settings.qualities = Set(ChordQuality.allCases)
        settings.inversions = true
        settings.blackKeyRoots = true
        for item in settings.candidates() {
            #expect((55...67).contains(item.pitches[0].midiNumber), "\(item.symbol)")
        }
    }

    @Test func decoding() throws {
        let decoded = try JSONDecoder().decode(ChordSettings.self, from: Data(#"{"qualities":[],"inversions":true}"#.utf8))
        #expect(decoded.qualities == [.major, .minor])
        #expect(decoded.inversions)
        let roundTrip = try JSONDecoder().decode(ChordSettings.self, from: JSONEncoder().encode(ChordSettings()))
        #expect(roundTrip == ChordSettings())
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: Data("{}".utf8)).chords == ChordSettings())
    }
}
