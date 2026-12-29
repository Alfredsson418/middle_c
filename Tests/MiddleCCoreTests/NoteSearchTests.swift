import Testing
@testable import MiddleCCore

@Suite("Finding a missed note") struct NoteSearchTests {
    private let start = ContinuousClock.now

    private func search(_ target: String, _ clef: Clef = .treble, played: UInt8) -> NoteSearch {
        NoteSearch(after: .init(item: PracticeItem(pitch: SpelledPitch(target)!, clef: clef), played: played, isCorrect: false,
                                responseTime: .seconds(1), answeredAt: start))
    }

    private func on(_ note: UInt8, after seconds: Double = 1) -> NoteEvent {
        NoteEvent(kind: .on, midiNote: note, velocity: 100, timestamp: start + .seconds(seconds), source: .debug)
    }

    private func hint(_ target: String, played: UInt8, anyOctave: Bool = false) -> String {
        search(target, played: played).hint(acceptAnyOctave: anyOctave, naming: .scientific)
    }

    @Test func staysUntilFound() {
        var counted: Bool
        var search = search("F4", played: 64)
        #expect(!search.showsKey && !search.isFound)
        counted = search.handle(on(67), acceptAnyOctave: false)
        #expect(counted)
        #expect(search.showsKey && search.lastMiss == 67 && search.misses == 2)
        counted = search.handle(on(65), acceptAnyOctave: false)
        #expect(counted)
        #expect(search.isFound && !search.showsKey)
        counted = search.handle(on(60), acceptAnyOctave: false)
        #expect(!counted)
        #expect(search.misses == 2)
    }

    @Test func ignoresReleasesAndOldKeys() {
        var counted: Bool
        var search = search("F4", played: 64)
        counted = search.handle(NoteEvent(kind: .off, midiNote: 65, velocity: 0, timestamp: start + .seconds(1), source: .debug), acceptAnyOctave: false)
        #expect(!counted)
        counted = search.handle(on(65, after: 0), acceptAnyOctave: false)
        #expect(!counted)
        #expect(!search.isFound && search.misses == 1)
    }

    @Test func anyOctaveCounts() {
        var counted: Bool
        var search = search("F4", played: 64)
        counted = search.handle(on(77), acceptAnyOctave: true)
        #expect(counted && search.isFound)
    }

    @Test func hints() {
        #expect(hint("F4", played: 64) == "That was E4. This one is a step higher.")
        #expect(hint("C4", played: 67) == "That was G4. This one is 4 steps lower.")
        #expect(hint("C4", played: 72) == "That was C5. Right name: this one is an octave lower.")
        #expect(hint("F#4", played: 65) == "That was F4. Right place on the staff, and this one has a sharp.")
        #expect(hint("Bb4", played: 71) == "That was B4. Right place on the staff, and this one has a flat.")
        #expect(hint("F4", played: 66) == "That was F♯4. Right place on the staff, but this one has no sharp or flat.")
        // The nearest F, not the written one.
        #expect(hint("F4", played: 76, anyOctave: true) == "That was E5. This one is a step higher.")
    }

    @Test func theSecondMissNamesTheNote() {
        var search = search("F4", played: 64)
        _ = search.handle(on(62), acceptAnyOctave: false)
        #expect(search.hint(acceptAnyOctave: false, naming: .yamaha) == "That was D3. This one is F3: its key is marked.")
    }

    /// Whatever is played instead of whatever note, "higher" must never mean a lower key.
    @Test func hintsNeverPointTheWrongWay() {
        for target in (48...72).flatMap(SpelledPitch.spellings) {
            for played in 36...84 where played != target.midiNumber {
                let search = NoteSearch(after: .init(item: PracticeItem(pitch: target, clef: .treble), played: UInt8(played), isCorrect: false,
                                                     responseTime: .seconds(1), answeredAt: start))
                switch search.direction(acceptAnyOctave: false) {
                case .steps(let steps): #expect((steps > 0) == (target.midiNumber > played), "\(target) after \(played)")
                case .octaves(let octaves): #expect(octaves * 12 == target.midiNumber - played)
                case .sign: #expect(abs(target.midiNumber - played) <= 2)
                }
            }
        }
    }
}
