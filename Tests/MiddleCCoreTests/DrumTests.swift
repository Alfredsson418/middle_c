import Foundation
import Testing
@testable import MiddleCCore

@Suite("Pads")
struct PadTests {
    @Test("General MIDI: a 4×4 grid from note 36 has every piece, and no note two of them")
    func generalMIDI() {
        let layout = PadLayout.generalMIDI
        #expect(layout.pads.count == 16 && layout.pads.map(\.note) == Array(36...51))
        #expect(layout.pads.allSatisfy { $0.piece != nil })
        #expect(layout.pieces == Set(DrumPiece.allCases))
        let notes = DrumPiece.allCases.flatMap(\.notes)
        #expect(Set(notes).count == notes.count)
        #expect(layout.piece(for: 36) == .kick && layout.piece(for: 38) == .snare && layout.piece(for: 42) == .closedHat)
        // Not on the grid, but on some keyboards' pads.
        #expect(layout.piece(for: 35) == .kick && layout.piece(for: 57) == .crash && layout.piece(for: 72) == nil)
    }

    @Test("Setting up pads: learned notes stay unique, and a pad can play another piece or none")
    func setUp() throws {
        var layout = PadLayout.generalMIDI
        layout.setNote(72, ofPad: 0)
        #expect(layout.piece(for: 72) == .kick)
        // The snare's note, on pad 2: they swap.
        layout.setNote(38, ofPad: 1)
        #expect(layout.pads[1].note == 38 && layout.pads[2].note == 37)
        #expect(Set(layout.pads.map(\.note)).count == 16)
        layout.setPiece(nil, ofPad: 3)
        #expect(layout.piece(for: 39) == nil && !layout.pieces.contains(.clap))
        layout.setNote(200, ofPad: 0)
        layout.setNote(1, ofPad: 16)
        #expect(layout.pads[0].note == 72)
        #expect(try JSONDecoder().decode(PadLayout.self, from: JSONEncoder().encode(layout)) == layout)
    }

    @Test("Mac keys: four rows of four, held keys stay with the note they started")
    func typing() {
        #expect(Set(PadTypingKeyboard.keyPads.values) == Set(0..<16) && PadTypingKeyboard.labels.count == 16)
        var keys = PadTypingKeyboard(.generalMIDI)
        #expect(keys.keyDown(0x06) == .noteOn(36))   // Z, bottom left
        #expect(keys.keyDown(0x06) == nil)
        #expect(keys.keyDown(0x15) == .noteOn(51))   // 4, top right
        #expect(keys.keyDown(0x31) == nil)           // Space
        #expect(keys.keyUp(0x06) == .noteOff(36))
        #expect(keys.releaseAll() == [.noteOff(51)])
        #expect(keys.keyUp(0x15) == nil)
    }

    @Test("Only pieces with a pad are asked, and answers compare pieces")
    func asking() {
        var settings = DrumSettings()
        #expect(settings.candidates().map(\.piece) == [.kick, .snare, .closedHat, .openHat])
        settings.layout.setPiece(.ride, ofPad: 0)
        settings.kit = .full
        #expect(!settings.candidates().contains(DrumPieceItem(piece: .kick)))
        var quiz = Quiz<DrumPieceItem>()
        let start = ContinuousClock.now
        quiz.present(DrumPieceItem(piece: .snare), at: start)
        let hit = NoteEvent(kind: .on, midiNote: UInt8(DrumPiece.snare.note), velocity: 90, timestamp: start + .seconds(1), source: .debug)
        #expect(quiz.handle(hit, acceptAnyOctave: false)?.isCorrect == true)
    }

    @Test("Settings survive nonsense")
    func decoding() throws {
        let json = #"{"drums":{"groove":"none","loops":3,"tempos":{"rock":9000},"layout":{"pads":[{"note":36}]}}}"#
        let drums = try JSONDecoder().decode(PracticeSettings.self, from: Data(json.utf8)).drums
        #expect(drums.groove == Groove.all[0].id && drums.loops == 2 && drums.layout == .generalMIDI)
        #expect(drums.tempos["rock"] == MetronomeSettings.tempoRange.upperBound)
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: Data("{}".utf8)).drums == DrumSettings())
        var changed = PracticeSettings()
        changed.drums.groove = "funk"
        changed.drums.bpm = 88
        changed.drums.layout.setNote(80, ofPad: 5)
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(changed)) == changed)
    }
}

@Suite("Grooves")
struct GrooveTests {
    private let start = ContinuousClock.now
    private let rock = Groove.groove(id: "rock")!

    /// Plays every hit, moved as `change` says; nil leaves one out.
    private func play(_ take: GrooveTake, bpm: Double = 75, _ change: (Int, DrumPiece) -> Duration? = { _, _ in .zero }) -> KeyRun {
        var run = KeyRun(moments: take.moments, beatCount: take.plan.beatCount, anyOctave: false, grid: BeatGrid(start: start, bpm: bpm))
        let hits = take.moments.enumerated().flatMap { index, moment in
            take.pieces(atMoment: index).compactMap { piece in
                change(index, piece).map { (run.grid.time(ofBeat: moment.beat) + $0, piece.note) }
            }
        }
        for (time, note) in hits.sorted(by: { $0.0 < $1.0 }) { run.handle(noteOnAt: time, key: note) }
        run.advance(to: run.end + .seconds(1))
        return run
    }

    @Test("Every groove is well formed, playable on the standard pads with two hands, and starts on the beat", arguments: Groove.all)
    func wellFormed(_ groove: Groove) {
        #expect(!groove.title.isEmpty && MetronomeSettings.tempoRange.contains(groove.bpm))
        #expect(Set(groove.pieces).isSubset(of: PadLayout.generalMIDI.pieces))
        #expect(groove.hits.first?.step == 0 && Set(groove.hits) == groove.cells)
        let together = Dictionary(grouping: groove.hits, by: \.step).values.map(\.count).max() ?? 0
        #expect(together <= 3)
        let clean = play(GrooveTake(groove, loops: 2), bpm: Double(groove.bpm))
        #expect(TempoResult(clean).isClean)
    }

    @Test func idsAreUnique() {
        #expect(Set(Groove.all.map(\.id)).count == Groove.all.count)
        #expect(Groove.all.map(\.level).map { Groove.Level.allCases.firstIndex(of: $0)! } == Groove.all.map(\.level).map { Groove.Level.allCases.firstIndex(of: $0)! }.sorted())
    }

    @Test("Rows must agree")
    func rows() {
        func groove(_ rows: [DrumPiece: String]) -> Groove? { Groove(id: "a", title: "A", level: .first, bpm: 80, rows: rows) }
        #expect(groove([.kick: "x... x... x... x..."])?.bars == 1)
        #expect(groove([.kick: "x..."]) == nil)
        #expect(groove([.kick: "x... x... x... x...", .snare: "x..."]) == nil)
        #expect(groove([.kick: "x... x... x... x..o"]) == nil)
        #expect(groove([.kick: ".... .... .... ...."]) == nil)
        #expect(groove([:]) == nil)
    }

    @Test("A take repeats the groove, and marks fall back on its squares")
    func loops() {
        let take = GrooveTake(rock, loops: 2)
        #expect(take.moments.count == 16 && take.plan.beatCount == 8 && take.moments[8].beat == 4)
        // The second time round, the first snare is left out.
        let run = play(take) { index, piece in index == 10 && piece == .snare ? nil : .zero }
        #expect(run.marks.flatMap { $0 }.count { $0 == .missed } == 1)
        let marks = take.marks(run)
        #expect(marks.count == rock.cells.count)
        #expect(marks[.init(.snare, 4)] == .missed && marks[.init(.closedHat, 4)] == .right)
    }

    @Test("While it runs, only the time through that's being played is marked")
    func marksWhileRunning() {
        let take = GrooveTake(rock, loops: 2)
        var run = KeyRun(moments: take.moments, beatCount: 8, anyOctave: false, grid: BeatGrid(start: start, bpm: 75))
        for index in 0..<9 {
            for piece in take.pieces(atMoment: index) { run.handle(noteOnAt: run.grid.time(ofBeat: take.moments[index].beat), key: piece.note) }
        }
        #expect(Set(take.marks(run).keys) == [.init(.closedHat, 0), .init(.kick, 0)])
    }

    @Test("Says which piece leans which way, and keeps it")
    func tendency() throws {
        let take = GrooveTake(rock, loops: 2)
        let run = play(take) { _, piece in piece == .snare ? .milliseconds(30) : piece == .kick ? .milliseconds(-5) : .zero }
        #expect(TempoResult(run).isClean)
        #expect(take.tendency(run) == "Your snare lands 30 ms late on average")
        #expect(take.tendency(play(take)) == "Everything right on the beat on average")
        let snare = try #require(take.results(run).first { $0.piece == .snare })
        #expect(snare.right == 4 && snare.total == 4)

        var book = StatsBook()
        book.record(run, of: take, at: .now)
        let kept = try #require(book.entries["drumGrooves:hit:snare"]?.averageOffset)
        #expect(abs(kept - 0.03) < 1e-6)
        #expect(book.entries["drumGrooves:rock"]?.correct == 1)
        #expect(book.history.days.values.first?["drumGrooves"]?.correct == 1)
        let copy = try JSONDecoder.stats.decode(StatsBook.self, from: JSONEncoder.stats.encode(book))
        #expect(copy.entries["drumGrooves:hit:snare"]?.averageOffset == kept)
        // Pieces belong to the groove; the groove is measured by the beat, a pad by the time to find it.
        #expect(ModeStanding(book, mode: "drumGrooves").seen == 1)
        #expect(Mastery.Measure(mode: "drumPads") == .responseTime && Mastery.Measure(mode: "drumGrooves") == .beatDistance)
        #expect(DrumPieceItem(piece: .kick).statsKey == "drumPads:kick")
    }

    @Test("A wrong pad, and one too many")
    func wrongPad() {
        let take = GrooveTake(Groove.groove(id: "kickSnare")!, loops: 1)
        var run = KeyRun(moments: take.moments, beatCount: 4, anyOctave: false, grid: BeatGrid(start: start, bpm: 60))
        run.handle(noteOnAt: start, key: DrumPiece.kick.note)
        run.handle(noteOnAt: start + .milliseconds(20), key: DrumPiece.kick.note)
        run.handle(noteOnAt: start + .seconds(1), key: DrumPiece.clap.note)
        run.handle(noteOnAt: start + .seconds(2), key: DrumPiece.kick.note)
        run.handle(noteOnAt: start + .seconds(3), key: DrumPiece.snare.note)
        #expect(TempoResult(run).summary(keyName: "pad") == "3 right, 1 wrong pad, 1 extra")
    }

    @Test("Each groove keeps its own tempo")
    func tempo() {
        var settings = DrumSettings()
        settings.bpm += 10
        let changed = settings.bpm
        settings.groove = "rock"
        #expect(settings.bpm == rock.bpm)
        settings.groove = Groove.all[0].id
        #expect(settings.bpm == changed && changed == Groove.all[0].bpm + 10)
    }
}

@Suite("Instruments")
struct InstrumentTests {
    @Test("Each has its own daily session, and older files keep the piano's")
    func sessions() throws {
        let day = PracticeDay(.now, calendar: .current)
        var book = StatsBook()
        book[sessionOn: .piano] = DailySession(blocks: [DailyBlock(mode: "noteID", minutes: 5)], day: day)
        #expect(book.dailySession != nil && book[sessionOn: .drums] == nil)
        book[sessionOn: .drums] = DailySession(blocks: [DailyBlock(mode: "drumPads", minutes: 5)], day: day)
        let copy = try JSONDecoder.stats.decode(StatsBook.self, from: JSONEncoder.stats.encode(book))
        #expect(copy[sessionOn: .piano]?.blocks.map(\.mode) == ["noteID"] && copy[sessionOn: .drums]?.blocks.map(\.mode) == ["drumPads"])
    }

    @Test("Progress keeps instruments apart; the days practised are shared")
    func progress() {
        let day = PracticeDay(.now, calendar: .current)
        var history = PracticeHistory()
        for mode in ["noteID", "songs", "drumPads", "drumGrooves", "drumGrooves"] { history.record(mode: mode, isCorrect: true, seconds: 10, on: day) }
        func answers(_ instrument: Instrument) -> Int {
            PracticeTrend(history, period: .month, instrument: instrument, today: .now, calendar: .current).total.answers
        }
        #expect(answers(.piano) == 2 && answers(.drums) == 3)
        #expect(PracticeTrend(history, period: .month, today: .now, calendar: .current).total.answers == 5)
        #expect(history.activity(on: day)?.answers == 5)
        #expect(PracticeHistory().activity(on: day, instrument: .drums) == nil)
    }
}
