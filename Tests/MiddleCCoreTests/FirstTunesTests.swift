import Foundation
import Testing
@testable import MiddleCCore

@Suite("First tunes")
struct FirstTunesTests {
    static let items = Tune.all.flatMap { tune in TuneHands.allCases.map { TuneItem(tune: tune, hand: $0) } }

    @Test("Every tune fills its bars, stays under the hand and ends at home", arguments: items)
    func wellFormed(_ item: TuneItem) {
        let score = item.score
        for staff in item.hand.hands.indices {
            #expect(score.events.filter { $0.staff == staff }.reduce(0) { $0 + $1.symbol.ticks } == score.barCount * score.ticksPerBar, "\(item.tune.title)")
        }
        // Nothing written over a bar line.
        #expect(score.events.allSatisfy { $0.start % score.ticksPerBar + $0.symbol.ticks <= score.ticksPerBar }, "\(item.tune.title)")
        #expect((3...5).contains(item.tune.letters.count))
        #expect(item.pitches.allSatisfy { item.finger(on: $0.midiNumber) != nil })
        #expect(score.events.last { $0.staff == 0 && !$0.isRest }?.notes[0].pitch.midiNumber == item.hand.hands[0].keys(in: item.tune.position)[0])
        #expect(item.moments.flatMap(\.notes) == item.pitches.map(\.midiNumber) && item.noteEvents.count == item.pitches.count)
        #expect(item.bandTune.beats == item.tune.barCount * item.tune.beatsPerBar)
        #expect(item.score.beatsPerBar == item.tune.beatsPerBar && item.tune.style.offbeat == 0.5)
    }

    @Test("What falls on the first beat fits the band's chord, except where it leans on it")
    func harmony() {
        for tune in Tune.all {
            let moments = TuneItem(tune: tune, hand: .right).moments
            let bar = tune.beatsPerBar
            let fits = moments.filter { $0.beat.truncatingRemainder(dividingBy: Double(bar)) == 0 }
                .map { tune.chords[Int($0.beat) / bar].contains($0.notes[0]) }
            #expect(fits.count { $0 } * 4 >= fits.count * 3, "\(tune.title)")
            #expect(tune.chords.last?.root == tune.position.scale.tonic)
        }
    }

    @Test("Thumbs are 1, on middle C and on the G below it")
    func fingers() {
        #expect(Hand.right.keys() == [60, 62, 64, 65, 67] && Hand.left.keys() == [48, 50, 52, 53, 55])
        #expect(Hand.right.finger(on: 60) == 1 && Hand.right.finger(on: 67) == 5)
        #expect(Hand.left.finger(on: 48) == 5 && Hand.left.finger(on: 55) == 1)
        #expect(Hand.right.finger(on: 61) == nil && Hand.right.finger(on: 72) == nil)
    }

    @Test("The hand can lie somewhere else, with the same fingers")
    func positions() {
        #expect(Hand.right.keys(in: .g) == [67, 69, 71, 72, 74] && Hand.left.keys(in: .g) == [43, 45, 47, 48, 50])
        #expect(Hand.right.keys(in: .d) == [62, 64, 65, 67, 69] && Hand.right.keys(in: .a) == [69, 71, 72, 74, 76])
        #expect(Hand.right.finger(on: 67, in: .g) == 1 && Hand.left.finger(on: 43, in: .g) == 5 && Hand.right.finger(on: 60, in: .g) == nil)
        #expect(HandPosition.c.place(.right) == "thumb on middle C" && HandPosition.c.place(.left) == "little finger on the C below middle C")
        #expect(HandPosition.g.place(.right) == "thumb on the G above middle C" && HandPosition.g.place(.left) == "little finger on the second G below middle C")
        // The hands never share a key.
        for position in HandPosition.allCases { #expect(Hand.left.keys(in: position)[4] < Hand.right.keys(in: position)[0]) }
        #expect(Set(Tune.all.map(\.position)) == Set(HandPosition.allCases))
    }

    @Test("Tunes come easiest first, by how many notes they have")
    func levels() {
        var settings = FirstTunesSettings()
        #expect(settings.candidates().count == Tune.all.count)
        settings.level = .threeNotes
        #expect(settings.candidates().map(\.tune.id) == ["upAndDown", "hotCrossBuns", "auClair", "threeNoteWaltz"])
        settings.level = .fiveNotes
        settings.hand = .left
        #expect(settings.candidates().first?.statsKey == "firstTunes:mary-left")
        #expect(Set(Tune.all.map(\.id)).count == Tune.all.count)
        settings.level = .newPositions
        #expect(settings.candidates().map(\.tune.id) == ["auntRhody", "cuckoo", "eveningWalk", "musicBox"])
        let inC = Tune.all.filter { $0.position == .c }.map(\.letters.count)
        #expect(inC == inC.sorted() && Tune.all.prefix(inC.count).allSatisfy { $0.position == .c })
    }

    @Test("It waits for the right key, and says where it is")
    func waits() throws {
        let item = TuneItem(tune: Tune.tune(id: "hotCrossBuns")!, hand: .right)
        var judge = AnswerJudge(item.expectation(acceptAnyOctave: true))
        #expect(judge.nextKeys == [64])
        #expect(judge.handle(noteOn: 62) == .step(note: 62, correct: false))
        #expect(judge.nextKeys == [64])
        #expect(item.hint(Miss(notes: [62], count: 1)) == "That was D. Look a step higher.")
        for note in item.pitches.dropLast() { _ = judge.handle(noteOn: note.midiNumber) }
        #expect(judge.handle(noteOn: 60) == .finished(correct: false))
    }

    @Test("The left hand holds what it can reach of each bar's chord", arguments: Tune.all)
    func bothHands(_ tune: Tune) {
        for hands in [TuneHands.both, .chords] {
            let held = TuneItem(tune: tune, hand: hands).score.events.filter { $0.staff == 1 }
            #expect(held.count == tune.barCount)
            for (event, chord) in zip(held, tune.chords) {
                let keys = event.notes.map(\.pitch.midiNumber)
                #expect(hands == .both ? keys.count == 1 : (2...3).contains(keys.count), "\(tune.title): \(chord.symbol)")
                #expect(keys.allSatisfy { chord.contains($0) } && keys == keys.sorted())
            }
        }
        // The root when it's there.
        #expect(TuneItem(tune: tune, hand: .both).score.events.first { $0.staff == 1 }?.notes[0].pitch.midiNumber
            == Hand.left.keys(in: tune.position)[0])
    }

    @Test("With both hands it waits for both, in any order, and says which one slipped")
    func waitsForBoth() {
        let item = TuneItem(tune: Tune.tune(id: "hotCrossBuns")!, hand: .both)
        var judge = AnswerJudge(item.expectation(acceptAnyOctave: true))
        #expect(judge.nextKeys == [64, 48] && item.walk([]).open == [0, 1])
        #expect(judge.handle(noteOn: 48) == .step(note: 48, correct: true))
        #expect(judge.nextKeys == [64] && item.walk([48]).open == [0])
        #expect(judge.handle(noteOn: 62) == .step(note: 62, correct: false))
        #expect(item.hint(Miss(notes: [62], count: 1, position: item.position(in: judge))) == "That was D. Look a step higher.")
        #expect(judge.handle(noteOn: 64) == .step(note: 64, correct: true))
        #expect(judge.nextKeys == [62])
        #expect(item.walk([48, 62, 64]).marks.prefix(3) == [.missed, .right, nil])
        // The left hand's slip is put down to the left hand.
        var left = AnswerJudge(item.expectation(acceptAnyOctave: true))
        _ = left.handle(noteOn: 50)
        #expect(item.position(in: left) == 1)
        #expect(item.hand(on: 48) == .left && item.finger(on: 48) == 5 && item.finger(on: 60) == 1)
        #expect(TuneHands.right.next == .both && TuneHands.both.next == .chords && TuneHands.chords.next == nil)
    }

    @Test("The time kept is from note to note, however long it took to begin")
    func time() {
        let item = TuneItem(tune: Tune.all[0], hand: .right), start = ContinuousClock.now
        let onsets = (0..<item.pitches.count).map { start + .seconds($0) }
        #expect(item.statsTime(responseTime: .seconds(90), onsets: onsets) == .seconds(1))
        #expect(item.statsTime(responseTime: .seconds(item.pitches.count), onsets: []) == .seconds(1))
    }

    @Test("The band waits for a clean try, but not for ever")
    func band() {
        let item = TuneItem(tune: Tune.all[0], hand: .right)
        var stats = NoteStats()
        #expect(!item.isReadyForBand(nil) && !item.isReadyForBand(stats))
        for _ in 0..<3 {
            #expect(!item.isReadyForBand(stats))
            stats.record(isCorrect: false, responseTime: .seconds(1), at: .now)
        }
        #expect(item.isReadyForBand(stats))
        var clean = NoteStats()
        clean.record(isCorrect: true, responseTime: .seconds(1), at: .now)
        #expect(item.isReadyForBand(clean))
    }

    @Test("Settings survive saving, and odd values don't")
    func settings() throws {
        var settings = PracticeSettings()
        settings.firstTunes.hand = .left
        settings.firstTunes.level = .threeNotes
        settings.firstTunes.lightsNextKey = false
        settings.firstTunes.bpm = 60
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings)) == settings)
        let odd = #"{"firstTunes":{"hand":"foot","bpm":900,"bandVolume":-1}}"#
        let read = try JSONDecoder().decode(PracticeSettings.self, from: Data(odd.utf8)).firstTunes
        #expect(read.hand == .right && read.bpm == 120 && read.bandVolume == 0)
    }

    @Test("The daily session suggests it only to those who have begun")
    func daily() {
        var book = StatsBook()
        #expect(DailyPlanner.leavingOutUnstarted(["noteID", "firstTunes"], book: book) == ["noteID"])
        #expect(DailyPlanner.leavingOutUnstarted(["firstTunes"], book: book) == ["firstTunes"])
        book.record(Self.items[0], isCorrect: true, responseTime: .seconds(9), at: .now)
        #expect(DailyPlanner.leavingOutUnstarted(["noteID", "firstTunes"], book: book) == ["noteID", "firstTunes"])
    }
}
