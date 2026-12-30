import Foundation
import Testing
@testable import MiddleCCore

@Suite("Chord backing")
struct BackingTests {
    @Test("Every backing fills its bars, stays playable, and has a melody that fits its chords")
    func backings() {
        #expect(Set(Backing.all.map(\.id)).count == Backing.all.count)
        for backing in Backing.all {
            let tune = backing.bandTune
            #expect(backing.chords.count >= 4 && backing.chords.count % 4 == 0, "\(backing.id)")
            #expect(!tune.notes.contains { $0.part == .chords } && tune.parts == [.drums, .bass, .lead], "\(backing.id)")
            #expect(tune.melody.allSatisfy { (60...96).contains($0.note) && $0.beat >= 0 && $0.beat + $0.length <= Double(tune.beats) }, "\(backing.id)")
            for chord in backing.chords {
                for shape in BackingShape.allCases {
                    let keys = chord.keys(shape)
                    #expect(Set(keys.map { $0 % 12 }) == Set(chord.pitchClasses) && keys.allSatisfy { (48...80).contains($0) }, "\(chord.symbol)")
                }
                #expect(chord.noteNames.split(separator: " ").count == chord.pitchClasses.count)
            }
            guard backing.level != .tunes else { continue }
            #expect(tune.melody.allSatisfy { backing.chords[tune.bar(atBeat: $0.beat)].contains($0.note) }, "\(backing.id)")
        }
        #expect(BackingLevel.allCases.filter { $0 != .all }.allSatisfy { level in Backing.all.count { $0.level == level } >= 3 })
        for backing in Backing.all where [.borrowed, .changingKey].contains(backing.level) {
            let scale = Set(backing.bandTune.scale.notes!.map(\.pitchClass))
            #expect(backing.chords.contains { !scale.isSuperset(of: $0.pitchClasses) }, "\(backing.id)")
        }
        #expect(Backing.backing(id: "inF")?.chords[2].symbol == "B♭" && Backing.backing(id: "twoFiveOne")?.chords[2].noteNames == "C E G B")
    }

    @Test("Close together, the hand moves less than from root to root")
    func shapes() {
        func distance(_ shape: BackingShape) -> Int {
            Backing.all.reduce(0) { sum, backing in
                sum + zip(backing.chords, backing.chords.dropFirst()).reduce(0) { $0 + abs($1.0.keys(shape)[0] - $1.1.keys(shape)[0]) }
            }
        }
        #expect(distance(.close) < distance(.rootPosition))
    }

    // MARK: By yourself

    private func judge(_ chords: [Set<Int>]) -> AnswerJudge { AnswerJudge(.chords(chords)) }
    private let c: Set = [0, 4, 7], f: Set = [5, 9, 0], g: Set = [7, 11, 2]

    @Test("Chords in any voicing, together or broken, each until it's there")
    func chordsInOrder() {
        var judge = judge([c, f])
        for key in [52, 60, 67] { _ = judge.handle(noteOn: key) }
        #expect(judge.progress == 1)
        for key in [52, 60, 67] { _ = judge.handle(noteOff: key) }
        #expect(judge.handle(noteOn: 62) == .step(note: 62, correct: false))
        #expect(judge.missedAt == [1] && judge.missesInARow == 1)
        for key in [53, 57] { _ = judge.handle(noteOn: key) }
        #expect(judge.handle(noteOn: 72) == .finished(correct: false))
    }

    @Test("A held common note counts, a doubled one isn't a miss, and the same chord has to be played again")
    func heldNotes() {
        var judge = judge([c, f, f, g])
        for key in [48, 52, 55] { _ = judge.handle(noteOn: key) }
        // The octave a moment later.
        #expect(judge.handle(noteOn: 60) == .step(note: 60, correct: true))
        for key in [48, 52, 55] { _ = judge.handle(noteOff: key) }
        for key in [53, 57] { _ = judge.handle(noteOn: key) }
        #expect(judge.progress == 2)
        #expect(judge.handle(noteOn: 65) == .step(note: 65, correct: true) && judge.progress == 2)
        for key in [57, 60] { _ = judge.handle(noteOn: key) }
        #expect(judge.progress == 3)
        #expect(judge.handle(noteOn: 72) == .pending)
        #expect(judge.mistakes == 0)
        for key in [53, 57, 60, 65, 72] { _ = judge.handle(noteOff: key) }
        for key in [55, 59] { _ = judge.handle(noteOn: key) }
        #expect(judge.handle(noteOn: 62) == .finished(correct: true))
    }

    // MARK: With the band

    private let start = ContinuousClock.now
    private func run(_ id: String = "thereAndBack") -> BackingRun {
        BackingRun(Backing.backing(id: id)!, grid: BeatGrid(start: start, bpm: 60), tolerance: .milliseconds(120))
    }
    private func on(_ run: inout BackingRun, _ keys: [Int], at beat: Double) {
        for key in keys { run.handle(NoteEvent(kind: .on, midiNote: UInt8(key), velocity: 80, timestamp: start + .seconds(beat), source: .debug)) }
    }
    private func off(_ run: inout BackingRun, _ keys: [Int], at beat: Double) {
        for key in keys { run.handle(NoteEvent(kind: .off, midiNote: UInt8(key), velocity: 0, timestamp: start + .seconds(beat), source: .debug)) }
    }

    @Test("Any rhythm in the bar will do; early belongs to the bar that's coming")
    func marks() {
        // C F G C C F G C
        var run = run()
        on(&run, [48, 52, 55], at: -0.2)
        off(&run, [48, 52, 55], at: 1)
        on(&run, [48, 52, 55], at: 2)
        off(&run, [48, 52, 55], at: 3)
        #expect(run.current == 0 && run.shown[0] == .full(onTheBeat: true))
        for (index, key) in [53, 57, 60].enumerated() { on(&run, [key], at: 4 + Double(index)) }
        off(&run, [53, 57, 60], at: 7)
        on(&run, [55, 59], at: 8)
        off(&run, [55, 59], at: 9)
        on(&run, [49], at: 12)
        run.advance(to: start + .seconds(40))
        #expect(run.marks[0] == .full(onTheBeat: true) && run.marks[1] == .full(onTheBeat: false))
        #expect(run.marks[2] == .partly && run.marks[3] == BackingRun.Mark.none)
        #expect(run.extras == 1 && run.fullCount == 2 && !run.isClean && run.current == nil)
        #expect(run.summary == "2 of 8 chords last time round")
    }

    @Test("A chord held through two bars of it counts in both, and every chord makes a clean round")
    func heldOver() {
        var run = run("backAndForth")
        var last: [Int] = []
        for (bar, chord) in Backing.backing(id: "backAndForth")!.chords.enumerated() {
            let keys = chord.keys(.close), beat = Double(bar * 4)
            if keys != last {
                off(&run, last, at: beat - 0.1)
                on(&run, keys, at: beat)
            }
            last = keys
        }
        run.advance(to: start + .seconds(40))
        #expect(run.isClean && run.onTheBeatCount == 8 && run.share == 1)
        #expect(run.summary == "Every chord, right on the first beat")
    }

    @Test("Settings survive saving, and odd ones are put right")
    func settings() throws {
        var settings = BackingSettings()
        settings.level = .sevenths
        settings.shape = .close
        #expect(try JSONDecoder().decode(BackingSettings.self, from: JSONEncoder().encode(settings)) == settings)
        let odd = try JSONDecoder().decode(BackingSettings.self, from: Data(#"{"bpm": 900, "level": "none", "bandVolume": 7}"#.utf8))
        #expect(odd.bpm == 140 && odd.level == .all && odd.bandVolume == 1)
        #expect(settings.candidates().count == 4)
    }

    @Test("A hint says what the chord is made of")
    func hint() {
        let item = BackingItem(Backing.backing(id: "fromMinor")!)
        #expect(item.hint(Miss(notes: [62], count: 1)) == "That was D. Am is A C E.")
        #expect(item.hint(Miss(notes: [62], count: 2, position: 1)) == "That was D. F is F A C: its keys are marked.")
    }
}
