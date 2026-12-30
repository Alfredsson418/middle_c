import Foundation
import Testing
@testable import MiddleCCore

@Suite struct SongTests {
    // MARK: Writing test files

    private func note(_ pitch: String?, _ duration: Int, _ type: String, staff: Int = 1, voice: Int = 1, _ extra: String = "", chord: Bool = false) -> String {
        let what = pitch.map { name in
            let p = SpelledPitch(name)!
            return "<pitch><step>\(p.letter.name)</step>\(p.accidental == .natural ? "" : "<alter>\(p.accidental.offset)</alter>")<octave>\(p.octave)</octave></pitch>"
        } ?? "<rest/>"
        return "<note>\(chord ? "<chord/>" : "")\(what)<duration>\(duration)</duration><voice>\(voice)</voice><type>\(type)</type>\(extra)<staff>\(staff)</staff></note>"
    }

    private func file(_ bars: [String], divisions: Int = 2, fifths: Int = 0, time: (Int, Int) = (4, 4), staves: Int = 1, implicitFirst: Bool = false) -> Data {
        let measures = bars.enumerated().map { index, bar in
            let attributes = index > 0 ? "" : """
                <attributes><divisions>\(divisions)</divisions><key><fifths>\(fifths)</fifths></key><time><beats>\(time.0)</beats><beat-type>\(time.1)</beat-type></time><staves>\(staves)</staves><clef number="1"><sign>G</sign><line>2</line></clef>\(staves > 1 ? "<clef number=\"2\"><sign>F</sign><line>4</line></clef>" : "")</attributes><sound tempo="90"/>
                """
            return "<measure number=\"\(index + 1)\"\(index == 0 && implicitFirst ? " implicit=\"yes\"" : "")>\(attributes)\(bar)</measure>"
        }.joined()
        return Data("""
            <?xml version="1.0"?><!DOCTYPE score-partwise PUBLIC "-//Recordare//DTD MusicXML 4.0 Partwise//EN" "http://www.musicxml.org/dtds/partwise.dtd">
            <score-partwise version="4.0"><part-list><score-part id="P1"><part-name>Piano</part-name></score-part></part-list><part id="P1">\(measures)</part></score-partwise>
            """.utf8)
    }

    private func names(_ score: Score, staff: Int = 0) -> [String] {
        score.events.filter { $0.staff == staff }.map { $0.isRest ? "r" : $0.notes.map(\.pitch.id).joined(separator: "+") }
    }

    // MARK: Reading

    @Test func twoStavesWithChordsAndTies() throws {
        let tie = "<tie type=\"start\"/>", stop = "<tie type=\"stop\"/>"
        let song = try Song(data: file([
            note("G4", 2, "quarter") + note("B4", 2, "quarter", chord: true) + note(nil, 2, "quarter") + note("C5", 4, "half", tie)
                + "<backup><duration>8</duration></backup>" + note("C3", 8, "whole", staff: 2, voice: 5),
            note("C5", 8, "whole", stop),
        ], staves: 2), name: "Untitled")
        #expect(song.title == "Untitled" && song.bpm == 90 && song.omissions.isEmpty)
        #expect(song.score.clefs == [.treble, .bass] && song.score.barCount == 2)
        #expect(names(song.score) == ["G4+B4", "r", "C5", "C5"])
        // The bar with nothing in the left hand gets a rest.
        #expect(names(song.score, staff: 1) == ["C3", "r"])

        let passage = SongPassage(song.score)
        #expect(passage.moments.map(\.keys) == [[67, 71, 48], [72]])
        #expect(passage.moments[1].ticks == [72], "a tied note is one key, held")
        #expect(passage.moments[1].notes[0].count == 2)
        #expect(SongPassage(song.score, hands: .left).moments.map(\.keys) == [[48]])
        // From the second bar the tie's end is a note to play.
        #expect(SongPassage(song.score, bars: 1..<2).moments.map(\.keys) == [[72]])
    }

    @Test func signsLastForTheBar() throws {
        let song = try Song(data: file([
            ["F#4", "G4", "F4", "F4", "F#4", "C#5", "C5", "Bb4"].map { note($0, 1, "eighth") }.joined(),
            note("F#4", 8, "whole"),
        ], fifths: 1), name: "x")
        #expect(song.score.events.flatMap(\.notes).map(\.sign) == [nil, nil, .natural, nil, .sharp, .sharp, .natural, .flat, nil])
    }

    @Test func aPickupCountsInToTheBar() throws {
        // An eighth before the bar.
        let song = try Song(data: file([note("G4", 1, "eighth"), note("C5", 8, "whole")], implicitFirst: true), name: "x")
        #expect(song.score.barLines == [0, 6, 54])
        let passage = SongPassage(song.score)
        #expect(passage.plan.onsets == [0.5, 1] && passage.plan.pickupBeats == 1 && passage.plan.beatCount == 5)
        // 1 2 3 and then the pickup in the fourth beat.
        #expect(passage.plan.countInBeats == 3)
        #expect(SongPassage(song.score, bars: 1..<2).plan == BeatPlan(beatsPerBar: 4, beatCount: 4, onsets: [0]))
    }

    @Test func sixEightIsCountedAndBeamedInEighths() throws {
        let song = try Song(data: file([(0..<6).map { _ in note("A4", 1, "eighth") }.joined()], time: (6, 8)), name: "x")
        #expect(song.score.ticksPerBar == 36 && song.score.barCount == 1)
        #expect(song.score.beamGroups.map(\.events) == [[0, 1, 2], [3, 4, 5]])
        #expect(SongPassage(song.score).plan.onsets == [0, 1, 2, 3, 4, 5])
        #expect(song.bpm == 180)
    }

    @Test func triplets() throws {
        let three = "<time-modification><actual-notes>3</actual-notes><normal-notes>2</normal-notes></time-modification>"
        let song = try Song(data: file([
            ["C5", "D5", "E5"].map { note($0, 2, "eighth", three) }.joined() + note("C5", 6, "quarter")
                + ["C5", "D5", "E5"].map { note($0, 4, "quarter", three) }.joined(),
        ], divisions: 6), name: "x")
        #expect(song.score.events.map(\.start) == [0, 4, 8, 12, 24, 32, 40])
        #expect(song.score.tripletGroups == [[0, 1, 2], [4, 5, 6]])
        #expect(song.score.beamGroups.map(\.events) == [[0, 1, 2]])
    }

    @Test func twoVoicesShareAStaff() throws {
        let song = try Song(data: file([
            note("C5", 4, "half") + note("D5", 4, "half") + "<backup><duration>8</duration></backup>"
                + note("E4", 8, "whole", voice: 2),
            note("C4", 8, "whole") + "<backup><duration>8</duration></backup>" + note(nil, 8, "whole", voice: 2),
        ]), name: "x")
        #expect(song.score.events.map(\.voice) == [0, 1, 0, 0])
        #expect(song.score.stems() == [.up, .down, .up, .up])
        #expect(SongPassage(song.score).moments.map(\.keys) == [[72, 64], [74], [60]])
    }

    @Test func whatIsLeftOutIsSaid() throws {
        let song = try Song(data: file([
            "<note><cue/><pitch><step>D</step><octave>5</octave></pitch><duration>8</duration><voice>1</voice><type>whole</type></note><backup><duration>8</duration></backup>" + note("C5", 8, "whole")
                + "<barline location=\"right\"><repeat direction=\"backward\"/></barline>",
        ]), name: "x")
        #expect(names(song.score) == ["C5"])
        #expect(song.omissions.count == 2)
    }

    @Test func doubleSharpsBecomeWhatTheySoundLike() throws {
        let odd = "<note><pitch><step>F</step><alter>2</alter><octave>4</octave></pitch><duration>8</duration><voice>1</voice><type>whole</type></note>"
        #expect(names(try Song(data: file([odd]), name: "x").score) == ["G4"])
    }

    @Test func problemsAreExplained() {
        func problem(_ data: Data) -> SongImportError? {
            do { _ = try Song(data: data, name: "x"); return nil } catch { return error as? SongImportError }
        }
        #expect(problem(Data("hello".utf8)) == .notMusicXML)
        #expect(problem(Data("<html><body/></html>".utf8)) == .notMusicXML)
        #expect(problem(Data("PK nothing".utf8)) == .notMusicXML)
        #expect(problem(Data("<score-timewise/>".utf8)) == .timewise)
        #expect(problem(file([note(nil, 8, "whole")])) == .noNotes)
        #expect(problem(file([note("C5", 1, "32nd")], divisions: 8)) == .unsupportedRhythm(bar: "1", what: "32nd notes"))
        #expect(problem(file([note("C5", 1, "quarter")], time: (5, 16))) == .unsupportedMeter("5/16"))
        for cut in [30, 60, 200] { #expect(problem(file([note("C5", 8, "whole")]).dropLast(cut)) != nil) }
        for error in [SongImportError.notMusicXML, .timewise, .noNotes, .tooBig, .unsupportedMeter("5/16")] { #expect(error.errorDescription != nil) }
    }

    @Test func ourOwnFilesComeBackTheSame() throws {
        var settings = PracticeSettings()
        settings.keySignatures.maxAccidentals = 7
        var rng = SeededRandomNumberGenerator(seed: 9)
        for hands in [PhraseHands.turns, .together] {
            settings.sightReading.hands = hands
            settings.sightReading.rhythm = .offbeats
            for _ in 0..<30 {
                let score = try #require(settings.nextPhrase(stats: StatsBook(), excluding: nil, using: &rng)?.score)
                let song = try Song(data: Data(MusicXML.document(for: score, title: "Two Hands").utf8), name: "x")
                #expect(song.title == "Two Hands" && song.score == score)
            }
        }
    }

    // MARK: Compressed files

    /// A zip archive with a container file and a score, both stored or deflated.
    private func archive(_ score: Data, deflate: Bool) throws -> Data {
        let container = Data("<container><rootfiles><rootfile full-path=\"music/score.xml\"/></rootfiles></container>".utf8)
        var body = Data(), directory = Data()
        func number(_ value: Int, _ count: Int) -> Data { Data((0..<count).map { UInt8(value >> (8 * $0) & 0xff) }) }
        let files = [("META-INF/container.xml", container), ("music/score.xml", score)]
        for (name, data) in files {
            let packed = deflate ? try (data as NSData).compressed(using: .zlib) as Data : data
            let common = number(20, 2) + number(0, 2) + number(deflate ? 8 : 0, 2) + number(0, 4) + number(0, 4)
                + number(packed.count, 4) + number(data.count, 4) + number(name.utf8.count, 2) + number(0, 2)
            directory += number(0x0201_4b50, 4) + number(20, 2) + common + number(0, 2) + number(0, 2) + number(0, 2) + number(0, 4)
                + number(body.count, 4) + Data(name.utf8)
            body += number(0x0403_4b50, 4) + common + Data(name.utf8) + packed
        }
        return body + directory + number(0x0605_4b50, 4) + number(0, 4) + number(files.count, 2) + number(files.count, 2)
            + number(directory.count, 4) + number(body.count, 4) + number(0, 2)
    }

    @Test(arguments: [true, false]) func compressedMusicXML(deflate: Bool) throws {
        let xml = file([note("C5", 8, "whole")])
        let packed = try archive(xml, deflate: deflate)
        #expect(try Song(data: packed, name: "x") == Song(data: xml, name: "x"))
        // Damaged anywhere, it's refused or read, but never a crash.
        for at in stride(from: 0, to: packed.count, by: 7) {
            var damaged = packed
            damaged[at] ^= 0xff
            _ = try? Song(data: damaged, name: "x")
            _ = try? Song(data: packed.prefix(at), name: "x")
        }
    }

    // MARK: Playing

    private func short() throws -> SongPassage {
        SongPassage(try Song(data: file([
            note("C5", 4, "half") + note("E5", 4, "half", chord: true) + note("D5", 4, "half")
                + "<backup><duration>8</duration></backup>" + note("C3", 8, "whole", staff: 2, voice: 5),
        ], staves: 2), name: "x").score)
    }

    @Test func walkingWaitsForEveryKey() throws {
        var walk = SongWalk(try short())
        #expect(!walk.hasBegun)
        #expect([48, 48, 76].map { walk.play($0) } == [.right, .ignored, .right])
        #expect(walk.next == 0 && walk.marks.count == 2)
        #expect([72, 73, 74, 74].map { walk.play($0) } == [.right, .wrong, .right, .ignored])
        #expect(walk.isFinished && walk.wrongKeys == 1 && walk.share == 0.5)
        #expect(walk.marks.values.count { $0 == .wrongKey } == 1 && walk.marks.count == 4)
    }

    @Test func inTimeEveryNoteIsJudged() throws {
        let passage = try short()
        let grid = BeatGrid(start: .now, bpm: 60)
        var run = KeyRun(moments: passage.keyMoments, beatCount: passage.plan.beatCount, anyOctave: false, grid: grid)
        for key in [72, 76] { run.handle(noteOnAt: grid.start, key: key) }
        run.handle(noteOnAt: grid.time(ofBeat: 2), key: 74)
        run.advance(to: grid.time(ofBeat: 4))
        let marks = passage.marks(run)
        #expect(marks.values.count { $0 == .right } == 3 && marks.values.count { $0 == .missed } == 1)
    }

    @Test func bestRuns() throws {
        var book = StatsBook()
        let key = SongBest.key(song: "Waltz.mxl", hands: .both, inTime: true)
        let runs = [(0.8, 60), (0.7, 90), (0.8, 70)].map { SongBest(share: $0.0, bpm: $0.1, date: Date(timeIntervalSince1970: 5)) }
        #expect(runs.map { book.recordSong($0, key: key) } == [true, false, true])
        #expect(try JSONDecoder.stats.decode(StatsBook.self, from: JSONEncoder.stats.encode(book)).songBests == book.songBests)
    }
}
