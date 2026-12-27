import Foundation
import Testing
@testable import MiddleCCore

@Suite("Key Signatures mode")
struct KeySignatureReadingTests {
    @Test("Defaults: name major keys and read notes, up to 2 sharps or flats, treble")
    func defaults() {
        let settings = KeySignatureSettings()
        #expect(settings.signatures.map(\.fifths) == [-2, -1, 0, 1, 2])
        let items = settings.candidates()
        let named = items.compactMap(\.tonic).map(\.description)
        #expect(Set(named) == ["B♭", "F", "C", "G", "D"])
        #expect(items.allSatisfy { $0.clef == nil || $0.clef == .treble })
        // No reading in C major: that's Note Identification.
        #expect(!items.contains { $0.key == .none && $0.clef != nil })
    }

    @Test("Naming accepts the tonic in any octave; reading needs the written pitch")
    func expectations() {
        let g = KeySignature(fifths: 1)!
        let name = KeySignatureItem(key: g, task: .name(.major))
        #expect(name.expectation(acceptAnyOctave: false) == .note(67, anyOctave: true))
        let minor = KeySignatureItem(key: g, task: .name(.minor))
        #expect(minor.tonic?.description == "E")
        #expect(minor.spokenName(.scientific) == "E minor")

        let read = KeySignatureItem(key: g, task: .read(SpelledPitch("F#5")!, .treble))
        #expect(read.expectation(acceptAnyOctave: true) == .note(78, anyOctave: false))
        #expect(read.octaveMatters && !name.octaveMatters)
    }

    @Test("Notes to read are what the key makes them, on the staff plus one ledger line", arguments: [1, 2, -3, 7, -7])
    func readingPitches(_ fifths: Int) {
        var settings = KeySignatureSettings()
        settings.maxAccidentals = 7
        settings.tasks = [.read]
        settings.clef = .grand
        let key = KeySignature(fifths: fifths)!
        let items = settings.candidates().filter { $0.key == key }
        #expect(items.count == 2 * KeySignatureSettings.positions.count)
        for item in items {
            guard case .read(let pitch, let clef) = item.task else { Issue.record("not a reading item"); continue }
            #expect(KeySignatureSettings.positions.contains(clef.staffPosition(of: pitch)))
            #expect(pitch.accidental == key.accidental(for: pitch.letter))
            // Nothing is drawn in front of it: the signature does the work.
            #expect(key.sign(for: pitch) == nil)
        }
    }

    @Test("Altered notes only: every note read carries the key's sharp or flat")
    func alteredOnly() {
        var settings = KeySignatureSettings()
        settings.tasks = [.read]
        settings.alteredNotesOnly = true
        let items = settings.candidates()
        #expect(!items.isEmpty)
        #expect(items.allSatisfy { $0.pitch.accidental != .natural })
        // G major: only Fs. F♯4 and F♯5 in treble.
        let g = items.filter { $0.key.fifths == 1 }.map(\.pitch.midiNumber)
        #expect(Set(g) == [66, 78])
    }

    @Test("Stats keys: per signature and task, the signature written as its major key")
    func statsKeys() {
        let eFlat = KeySignature(fifths: -3)!
        #expect(KeySignatureItem(key: eFlat, task: .name(.major)).statsKey == "keySignatures:name-major-Eb")
        #expect(KeySignatureItem(key: eFlat, task: .name(.minor)).statsKey == "keySignatures:name-minor-Eb")
        let a = KeySignatureItem(key: eFlat, task: .read(SpelledPitch("Ab4")!, .treble))
        let b = KeySignatureItem(key: eFlat, task: .read(SpelledPitch("Bb3")!, .bass))
        #expect(a.statsKey == "keySignatures:read-Eb" && a.statsKey == b.statsKey)
        // Every key in the mode carries the prefix.
        var settings = KeySignatureSettings()
        settings.maxAccidentals = 7
        settings.qualities = [.major, .minor]
        #expect(settings.candidates().allSatisfy { $0.statsKey.hasPrefix(KeySignatureItem.statsPrefix) })
    }

    @Test("Settings decode with defaults for missing or bad keys")
    func decoding() throws {
        let empty = try JSONDecoder().decode(KeySignatureSettings.self, from: Data("{}".utf8))
        #expect(empty == KeySignatureSettings())
        let odd = try JSONDecoder().decode(KeySignatureSettings.self,
                                           from: Data(#"{"tasks":[],"maxAccidentals":12,"qualities":["minor","bogus"]}"#.utf8))
        #expect(odd.tasks == KeySignatureSettings().tasks)
        #expect(odd.maxAccidentals == 7)
        #expect(odd.qualities == [.minor])
        var settings = KeySignatureSettings()
        settings.alteredNotesOnly = true
        settings.clef = .bass
        let roundTrip = try JSONDecoder().decode(KeySignatureSettings.self, from: JSONEncoder().encode(settings))
        #expect(roundTrip == settings)
        // Older practice settings without the field still load.
        let practice = try JSONDecoder().decode(PracticeSettings.self, from: Data("{}".utf8))
        #expect(practice.keySignatures == KeySignatureSettings())
    }
}
