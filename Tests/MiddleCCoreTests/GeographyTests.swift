import Foundation
import Testing
@testable import MiddleCCore

@Suite("Keyboard Geography")
struct GeographyTests {
    @Test("Any octave: seven naturals by default, named without an octave")
    func naturals() {
        let items = GeographySettings().candidates()
        #expect(items.map { $0.prompt(.scientific) } == ["C", "D", "E", "F", "G", "A", "B"])
        #expect(items.allSatisfy { !$0.octaveMatters })
    }

    @Test("Accidentals add both spellings of each black key, rare ones only on request")
    func accidentals() {
        var settings = GeographySettings()
        settings.includeAccidentals = true
        #expect(settings.candidates().count == 17)
        settings.includeRareSpellings = true
        #expect(settings.candidates().count == 21)
    }

    @Test("Given octave: every name in every octave, shown in the chosen octave naming")
    func givenOctave() {
        var settings = GeographySettings()
        settings.octaveMode = .given
        settings.lowestOctave = 3
        settings.highestOctave = 4
        let items = settings.candidates()
        #expect(items.count == 14)
        let c4 = items.first { $0.pitch == .middleC }!
        #expect(c4.prompt(.scientific) == "C4")
        #expect(c4.prompt(.yamaha) == "C3")
    }

    @Test("Reversed octave bounds still work; notes off an 88-key piano are dropped")
    func bounds() {
        var settings = GeographySettings()
        settings.octaveMode = .given
        settings.lowestOctave = 7
        settings.highestOctave = 7
        #expect(settings.candidates().map(\.pitch.id) == ["C7", "D7", "E7", "F7", "G7", "A7", "B7"])
        settings.lowestOctave = 1
        settings.highestOctave = 0
        #expect(settings.octaves == 0...1)
        #expect(!settings.candidates().contains { $0.pitch.id == "C0" })
        #expect(settings.candidates().contains { $0.pitch.id == "A0" })
    }

    @Test("Stats keys are namespaced, with the octave only when it matters")
    func statsKeys() {
        let any = GeographyItem(pitch: SpelledPitch("F#4")!, octaveMatters: false)
        let given = GeographyItem(pitch: SpelledPitch("F#3")!, octaveMatters: true)
        #expect(any.statsKey == "geography:F#")
        #expect(given.statsKey == "geography:F#3")
        #expect(PracticeItem(pitch: SpelledPitch("F#3")!, clef: .bass).statsKey == "noteID:bass:F#3")
    }

    @Test("Any octave accepts the name anywhere; a given octave needs that key")
    func answers() {
        let t0 = ContinuousClock.now
        func answer(_ item: GeographyItem, _ note: UInt8, anyOctave: Bool) -> Bool {
            var quiz = Quiz<GeographyItem>()
            quiz.present(item, at: t0)
            let event = NoteEvent(kind: .on, midiNote: note, velocity: 80, timestamp: t0 + .milliseconds(500), source: .debug)
            return quiz.handle(event, acceptAnyOctave: anyOctave)!.isCorrect
        }
        let fSharp = GeographyItem(pitch: SpelledPitch("F#4")!, octaveMatters: false)
        #expect(answer(fSharp, 42, anyOctave: true))   // F♯2
        #expect(answer(fSharp, 54, anyOctave: true))   // G♭3, same key
        let fSharp3 = GeographyItem(pitch: SpelledPitch("F#3")!, octaveMatters: true)
        #expect(!answer(fSharp3, 66, anyOctave: false)) // F♯4
        #expect(answer(fSharp3, 54, anyOctave: false))
    }

    @Test("Older settings without geography decode with its defaults")
    func decoding() throws {
        let old = try JSONDecoder().decode(PracticeSettings.self, from: Data(#"{"clefSetting":"bass"}"#.utf8))
        #expect(old.geography == GeographySettings())
        var settings = PracticeSettings()
        settings.geography.octaveMode = .given
        settings.geography.lowestOctave = 3
        let data = try JSONEncoder().encode(settings)
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: data) == settings)
    }
}
