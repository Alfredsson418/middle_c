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
        #expect(roots.count >= 11)
        for root in roots {
            let notes = SpelledChord(root: root, quality: quality).notes
            #expect(notes != nil, "\(root) \(quality)")
            let semitones = (notes ?? []).map { (($0.pitchClass - root.pitchClass) % 12 + 12) % 12 }
            #expect(semitones == quality.template.tones.map(\.semitones), "\(root) \(quality)")
        }
    }

    @Test func conventionalBlackKeyRoots() {
        let major = SpelledChord.roots(for: .major, blackKeys: true).dropFirst(7).map(\.description)
        #expect(major == ["D♭", "E♭", "G♭", "A♭", "B♭"])
        let minor = SpelledChord.roots(for: .minor, blackKeys: true).dropFirst(7).map(\.description)
        #expect(minor == ["C♯", "E♭", "F♯", "G♯", "B♭"])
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
            #expect(item.pitches.allSatisfy { ChordSettings.positions.contains(clef.staffPosition(of: $0)) })
        }
        // Every chord, inversion and clef gets at least one placement.
        let covered = Set(staff.map { "\($0.chord.symbol)-\($0.inversion)-\($0.clef!.rawValue)" })
        #expect(covered.count == settings.chords.count * 3 * 2)
    }

    @Test func symbolsSoundInTheMiddle() {
        var settings = ChordSettings()
        settings.presentations = [.symbol]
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
