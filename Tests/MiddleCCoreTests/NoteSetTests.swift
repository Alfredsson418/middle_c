import Foundation
import Testing
@testable import MiddleCCore

@Suite("Note sets")
struct NoteSetTests {
    private func settings(_ noteSet: NoteSet, clef: ClefSetting = .bass) -> PracticeSettings {
        var settings = PracticeSettings()
        settings.clefSetting = clef
        settings.noteSet = noteSet
        return settings
    }

    @Test("All notes is the whole range")
    func all() {
        let s = settings(.all)
        #expect(s.candidates() == s.rangeCandidates())
    }

    @Test("Landmarks are fixed per clef, whatever the range and accidentals")
    func landmarks() {
        var s = settings(.landmarks)
        s.bassRange.preset = .staffOnly
        s.includeAccidentals = true
        #expect(s.candidates().map(\.pitch.id) == ["C2", "C3", "F3", "C4"])
        s.clefSetting = .treble
        #expect(s.candidates().map(\.pitch.id) == ["C4", "G4", "C5", "C6"])
    }

    @Test("The bass clef's F and the treble clef's G sit on their clefs' lines")
    func landmarkLines() {
        #expect(Clef.bass.staffPosition(of: SpelledPitch("F3")!) == 6)
        #expect(Clef.treble.staffPosition(of: SpelledPitch("G4")!) == 2)
    }

    @Test("Grand staff landmarks include middle C once per clef")
    func grandLandmarks() {
        let middle = settings(.landmarks, clef: .grand).candidates().filter { $0.pitch == .middleC }
        #expect(Set(middle.map(\.clef)) == [.treble, .bass])
    }

    @Test("Lines and spaces split the range, ledger lines counting as lines")
    func linesAndSpaces() {
        var lines = settings(.lines)
        lines.bassRange.preset = .oneLedgerLine // E2…C4
        var spaces = lines
        spaces.noteSet = .spaces
        #expect(lines.candidates().map(\.pitch.id) == ["E2", "G2", "B2", "D3", "F3", "A3", "C4"])
        #expect(spaces.candidates().map(\.pitch.id) == ["F2", "A2", "C3", "E3", "G3", "B3"])
    }

    @Test("Accidentals stay on their natural's line")
    func linesWithAccidentals() {
        var s = settings(.lines)
        s.bassRange = RangeSetting(preset: .custom, custom: NoteRange(low: SpelledPitch("G2")!, high: SpelledPitch("A2")!))
        s.includeAccidentals = true
        #expect(s.candidates().map(\.pitch.id) == ["Gb2", "G2", "G#2"])
    }

    @Test("Custom pick uses only the picked notes on the practised clefs")
    func custom() {
        var s = settings(.custom)
        let bassD = PracticeItem(pitch: SpelledPitch("D3")!, clef: .bass)
        let trebleA = PracticeItem(pitch: SpelledPitch("A5")!, clef: .treble)
        s.customNotes = [bassD, trebleA]
        #expect(s.candidates() == [bassD])
        s.clefSetting = .grand
        #expect(Set(s.candidates()) == [bassD, trebleA])
    }

    @Test("An empty pick falls back to the whole range")
    func emptyFallsBack() {
        var s = settings(.custom)
        s.customNotes = [PracticeItem(pitch: SpelledPitch("A5")!, clef: .treble)]
        #expect(s.noteSetIsEmpty)
        #expect(s.candidates() == s.rangeCandidates())
    }

    @Test("Note set and pick round-trip, and older settings default to all notes")
    func codable() throws {
        var s = settings(.custom)
        s.customNotes = [PracticeItem(pitch: SpelledPitch("D3")!, clef: .bass)]
        let data = try JSONEncoder().encode(s)
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: data) == s)
        let old = try JSONDecoder().decode(PracticeSettings.self, from: Data(#"{"clefSetting":"bass"}"#.utf8))
        #expect(old.noteSet == .all)
        #expect(old.customNotes.isEmpty)
    }
}
