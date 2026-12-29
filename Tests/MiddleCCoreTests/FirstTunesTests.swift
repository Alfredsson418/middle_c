import Foundation
import Testing
@testable import MiddleCCore

@Suite("First tunes")
struct FirstTunesTests {
    static let items = Tune.all.flatMap { tune in Hand.allCases.map { TuneItem(tune: tune, hand: $0) } }

    @Test("Every tune fills its bars, stays under the hand and ends at rest on C", arguments: items)
    func wellFormed(_ item: TuneItem) {
        let score = item.score
        #expect(score.events.reduce(0) { $0 + $1.symbol.ticks } == score.barCount * score.ticksPerBar, "\(item.tune.title)")
        // Nothing written over a bar line.
        #expect(score.events.allSatisfy { $0.start % score.ticksPerBar + $0.symbol.ticks <= score.ticksPerBar }, "\(item.tune.title)")
        #expect((3...5).contains(item.tune.letters.count))
        #expect(item.pitches.allSatisfy { item.hand.finger(on: $0.midiNumber) != nil })
        #expect(item.pitches.last?.letter == .c)
        #expect(item.moments.count == item.pitches.count && item.noteEvents.count == item.pitches.count)
        #expect(item.bandTune.beats == item.tune.barCount * 4)
    }

    @Test("What falls on the first beat fits the band's chord, except where it leans on it")
    func harmony() {
        for tune in Tune.all {
            let moments = TuneItem(tune: tune, hand: .right).moments
            let fits = moments.filter { $0.beat.truncatingRemainder(dividingBy: 4) == 0 }
                .map { tune.chords[Int($0.beat) / 4].contains($0.notes[0]) }
            #expect(fits.count { $0 } * 4 >= fits.count * 3, "\(tune.title)")
            #expect(tune.chords.last?.symbol == "C")
        }
    }

    @Test("Thumbs are 1, on middle C and on the G below it")
    func fingers() {
        #expect(Hand.right.keys == [60, 62, 64, 65, 67] && Hand.left.keys == [48, 50, 52, 53, 55])
        #expect(Hand.right.finger(on: 60) == 1 && Hand.right.finger(on: 67) == 5)
        #expect(Hand.left.finger(on: 48) == 5 && Hand.left.finger(on: 55) == 1)
        #expect(Hand.right.finger(on: 61) == nil && Hand.right.finger(on: 72) == nil)
    }

    @Test("Tunes come easiest first, by how many notes they have")
    func levels() {
        var settings = FirstTunesSettings()
        #expect(settings.candidates().count == Tune.all.count)
        settings.level = .threeNotes
        #expect(settings.candidates().map(\.tune.id) == ["upAndDown", "hotCrossBuns", "auClair"])
        settings.level = .fiveNotes
        settings.hand = .left
        #expect(settings.candidates().first?.statsKey == "firstTunes:mary-left")
        #expect(Set(Tune.all.map(\.id)).count == Tune.all.count)
        #expect(Tune.all.map(\.letters.count) == Tune.all.map(\.letters.count).sorted())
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
