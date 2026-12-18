import Foundation
import Testing
@testable import MiddleCCore

@Suite("Play It Back")
struct PlayBackTests {
    @Test("Default: the white keys of the octave above middle C, any octave")
    func defaults() {
        let items = PlayBackSettings().candidates()
        #expect(items.map(\.pitch.id) == ["C4", "D4", "E4", "F4", "G4", "A4", "B4"])
        #expect(items.allSatisfy { !$0.octaveMatters })
    }

    @Test("Black keys are spelled with sharps; several octaves give one item per key")
    func blackKeys() {
        var settings = PlayBackSettings()
        settings.includeBlackKeys = true
        settings.lowestOctave = 3
        let items = settings.candidates()
        #expect(items.count == 24)
        #expect(items.contains { $0.pitch.id == "C#3" })
        #expect(!items.contains { $0.pitch.accidental == .flat })
    }

    @Test("Stats keys: note name for any octave, exact key otherwise")
    func statsKeys() {
        #expect(PlayBackItem(midi: 61, octaveMatters: false).statsKey == "playBack:C#")
        #expect(PlayBackItem(midi: 73, octaveMatters: false).statsKey == "playBack:C#")
        #expect(PlayBackItem(midi: 61, octaveMatters: true).statsKey == "playBack:C#4")
    }

    @Test("The reference is the C at or below the note")
    func reference() {
        #expect(PlayBackItem(midi: 67, octaveMatters: false).referenceMIDI == 60)
        #expect(PlayBackItem(midi: 60, octaveMatters: false).referenceMIDI == 60)
        #expect(PlayBackItem(midi: 47, octaveMatters: false).referenceMIDI == 36)
    }

    @Test("Older settings decode with defaults, and the settings round-trip")
    func decoding() throws {
        let old = try JSONDecoder().decode(PracticeSettings.self, from: Data(#"{"clefSetting":"bass"}"#.utf8))
        #expect(old.playBack == PlayBackSettings())
        var settings = PracticeSettings()
        settings.playBack.octaveMode = .given
        settings.playBack.playReference = false
        let data = try JSONEncoder().encode(settings)
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: data) == settings)
    }
}
