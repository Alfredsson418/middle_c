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

    private func settings(_ exercise: PlayBackExercise) -> PlayBackSettings {
        var settings = PlayBackSettings()
        settings.exercise = exercise
        return settings
    }

    @Test("Intervals: both notes, the first one shown, from any white key; stats per distance and direction")
    func intervals() throws {
        var settings = settings(.interval)
        settings.directions = [.up, .down]
        #expect(settings.candidates().count == 7 * 4 * 2)
        #expect(settings.statsKeys.count == 8 && settings.statsKeys.contains("playBack:interval-7-down"))
        let fifth = PlayBackItem(midi: 67, octaveMatters: false, sound: .interval(semitones: 7, .down))
        #expect(settings.allows(fifth) && fifth.notes == [67, 60] && fifth.givenNote == 67 && !fifth.usesReference)
        #expect(fifth.expectation(acceptAnyOctave: true) == .sequence([67, 60], anyOctave: false))
        #expect(fifth.name(.scientific) == "perfect 5th down")
        // Nothing off the end of a piano.
        settings.lowestOctave = 1
        settings.highestOctave = 7
        settings.intervals = [12]
        #expect(settings.candidates().allSatisfy { $0.notes.allSatisfy((21...108).contains) })
    }

    @Test("Chords: any voicing counts; stats per kind of chord")
    func chords() {
        let settings = settings(.chord)
        #expect(settings.statsKeys == ["playBack:chord-major", "playBack:chord-minor"])
        let chord = PlayBackItem(midi: 65, octaveMatters: false, sound: .chord(.minor))
        #expect(settings.allows(chord) && chord.notes == [65, 68, 72] && chord.name(.scientific) == "F minor")
        var judge = AnswerJudge(chord.expectation(acceptAnyOctave: false))
        _ = judge.handle(noteOn: 53)
        _ = judge.handle(noteOn: 60)
        #expect(judge.handle(noteOn: 56) == .finished(correct: true))
    }

    @Test("Melodies stay on the white keys within an octave, always move, and vary", arguments: 3...6)
    func melodies(length: Int) throws {
        var settings = settings(.melody)
        settings.melodyLengths = [length]
        var rng = SeededRandomNumberGenerator(seed: 7)
        var previous: PlayBackItem?
        var seen: Set<PlayBackItem> = []
        for _ in 0..<200 {
            let item = try #require(settings.next(stats: StatsBook(), excluding: previous, using: &rng))
            #expect(item != previous && settings.allows(item) && settings.statsKeys == [item.statsKey])
            #expect(item.notes.count == length && item.timedNoteCount == length)
            #expect(item.notes.allSatisfy { (60...72).contains($0) && SpelledPitch(midi: $0).accidental == .natural })
            #expect(zip(item.notes, item.notes.dropFirst()).allSatisfy { $0 != $1 && abs($0 - $1) <= 6 })
            #expect([0, 4, 7].contains(item.notes[0] % 12))
            seen.insert(item)
            previous = item
        }
        #expect(seen.count > 15)
        settings.melodyLengths = [length == 3 ? 4 : 3]
        #expect(!settings.allows(previous!))
    }

    @Test("Several lengths take turns")
    func lengths() {
        var settings = settings(.melody)
        settings.melodyLengths = [3, 5]
        var rng = SeededRandomNumberGenerator(seed: 2)
        let counts = Set((0..<40).compactMap { _ in settings.next(stats: StatsBook(), excluding: nil, using: &rng)?.notes.count })
        #expect(counts == [3, 5] && settings.statsKeys == ["playBack:melody-3", "playBack:melody-5"])
    }

    @Test("The exercises' settings survive saving; empty or odd ones fall back")
    func exerciseSettings() throws {
        var settings = settings(.chord)
        settings.intervals = [1, 12]
        settings.directions = [.down]
        settings.chordQualities = [.diminished7]
        settings.melodyLengths = [4, 5]
        #expect(try JSONDecoder().decode(PlayBackSettings.self, from: JSONEncoder().encode(settings)) == settings)
        let odd = #"{"exercise":"drums","intervals":[0,40],"directions":[],"chordQualities":["x"],"melodyLengths":[99]}"#
        #expect(try JSONDecoder().decode(PlayBackSettings.self, from: Data(odd.utf8)) == PlayBackSettings())
    }
}
