import Foundation
import Testing
@testable import MiddleCCore

@Suite("Ornaments")
struct OrnamentTests {
    static let items = OrnamentKind.allCases.flatMap { kind in kind.lines.indices.map { OrnamentItem(kind, line: $0) } }

    // MARK: In scores

    private func passage(_ right: String, fifths: Int = 0) -> SongPassage {
        let song = try! IncludedSong("x", "", "", .easy, fifths: fifths, bpm: 90, right: right, left: right.split(separator: "|").map { _ in "r=" }.joined(separator: " | ")).song()
        return SongPassage(song.score)
    }

    private func moments(_ right: String, fifths: Int = 0) -> [SongPassage.Moment] { passage(right, fifths: fifths).moments }

    @Test("Signs and small notes are played out within the note", arguments: [
        ("E4=:i", [64, 65, 64]), ("E4=:m", [64, 62, 64]), ("E4=:s", [65, 64, 62, 64]), ("(D4)E4=", [62, 64]), ("{F4}E4=", [65, 64]), ("(D4,F4)E4=", [62, 65, 64]),
    ])
    func strikes(text: String, keys: [Int]) {
        let strikes = moments(text)[0].strikes
        #expect(strikes.map(\.key) == keys)
        #expect(strikes[0].start == 0 && abs(strikes.last!.start + strikes.last!.length - 48) < 0.001)
    }

    @Test("Neighbours are in the key, and never more than a whole step off")
    func neighbours() {
        #expect(moments("E4=:i", fifths: 1)[0].strikes.map(\.key) == [64, 66, 64])
        #expect(moments("Bb4=:i", fifths: -2)[0].strikes.map(\.key) == [70, 72, 70])
        for fifths in -7...7 {
            for text in ["C4", "D4", "E4", "F4", "G4", "A4", "B4"] {
                let keys = moments("\(text)=:s", fifths: fifths)[0].strikes.map(\.key)
                #expect((1...2).contains(keys[0] - keys[1]) && (1...2).contains(keys[1] - keys[2]))
            }
        }
    }

    @Test("A leaning note takes half, a crushed one next to nothing")
    func graceLengths() {
        #expect(moments("{F4}E4=")[0].strikes[1].start == 24)
        #expect(moments("(F4)E4=")[0].strikes[1].start <= 2)
    }

    @Test("A file's ornaments and small notes are read")
    func file() throws {
        func note(_ step: String, _ more: String, before: String = "") -> String {
            "<note>\(before)<pitch><step>\(step)</step><octave>5</octave></pitch>\(before.isEmpty ? "<duration>2</duration>" : "")<voice>1</voice><type>\(before.isEmpty ? "half" : "eighth")</type>\(more)</note>"
        }
        let xml = """
        <score-partwise version="4.0"><part-list><score-part id="P1"><part-name>x</part-name></score-part></part-list><part id="P1">
        <measure number="1"><attributes><divisions>1</divisions><key><fifths>0</fifths></key><time><beats>4</beats><beat-type>4</beat-type></time><clef><sign>G</sign><line>2</line></clef></attributes>
        \(note("D", "", before: "<grace slash=\"yes\"/>"))\(note("C", "<notations><ornaments><mordent/></ornaments></notations>"))\(note("E", "", before: "<grace/>"))\(note("D", "<notations><ornaments><inverted-mordent/></ornaments></notations>"))
        </measure></part></score-partwise>
        """
        let song = try Song(data: Data(xml.utf8), name: "x"), events = song.score.events
        #expect(events.map(\.ornament) == [.mordent, .upperMordent])
        #expect(events.map(\.hasCrushedGraces) == [true, false])
        #expect(events.map { $0.graces.map(\.pitch.midiNumber) } == [[74], [76]])
        #expect(song.omissions.isEmpty)
    }

    @Test("In a song, ornaments can be played or left out, and other keys still count as slips")
    func walking() {
        var passage = passage("C4 D:s E F")
        func missed(_ keys: [Int]) -> (done: Bool, wrong: Int) {
            var walk = SongWalk(passage), wrong = 0
            for key in keys where walk.play(key) == .wrong { wrong += 1 }
            return (walk.isFinished, wrong)
        }
        #expect(missed([60, 62, 64, 65]) == (true, 0))
        #expect(missed([60, 64, 62, 60, 62, 64, 65]) == (true, 0))
        #expect(missed([60, 69, 62, 64, 65]) == (true, 1))
        // The trill's upper note is the one that comes next.
        passage = self.passage("C4 D:tr E F")
        #expect(missed([60, 62, 64, 62, 64, 62, 64, 65]) == (true, 0))
    }

    // MARK: Practice

    private func play(_ item: OrnamentItem, _ take: ConnectionTake, transpose: Int = 0) -> OrnamentRecorder {
        var recorder = OrnamentRecorder(item)
        let t0 = ContinuousClock.now
        let events = take.notes.flatMap { note in
            [(NoteEvent.Kind.on, note.on), (.off, note.off!)].map {
                NoteEvent(kind: $0.0, midiNote: UInt8(note.key + transpose), velocity: 80, timestamp: t0 + .seconds($0.1), source: .debug)
            }
        }
        for event in events.sorted(by: { $0.timestamp < $1.timestamp }) { _ = recorder.handle(event) }
        return recorder
    }

    /// The ornament's own notes further apart or closer, and everything after them later or not.
    private func stretched(_ item: OrnamentItem, by factor: Double, holdsUp: Bool) -> ConnectionTake {
        var take = item.example
        let own = take.notes.indices.filter { take.notes[$0].step == OrnamentItem.place }
        let begin = take.notes[own[0]].on, late = (take.notes[own.last!].on - begin) * (factor - 1)
        for index in take.notes.indices {
            let on = take.notes[index].on
            if own.contains(index) { take.notes[index].on = begin + (on - begin) * factor } else if holdsUp, take.notes[index].step > OrnamentItem.place { take.notes[index].on += late }
            take.notes[index].off = take.notes[index].on + 0.05
        }
        return take
    }

    @Test("The example is right, at any sensible speed and in any octave", arguments: items)
    func examples(item: OrnamentItem) {
        #expect(item.score.events.count == item.steps.count && item.steps.count > OrnamentItem.place + 1)
        #expect(item.steps.enumerated().allSatisfy { ($0.element.count > 1) == ($0.offset == OrnamentItem.place) })
        for speed in [0.8, 1, 1.3] {
            var take = item.example
            for index in take.notes.indices {
                take.notes[index].on *= speed
                take.notes[index].off! *= speed
            }
            for octave in [0, 12, -12] {
                let recorder = play(item, take, transpose: octave)
                #expect(recorder.isOver && recorder.missed.isEmpty)
                #expect(recorder.reading.isRight, "\(item.kind) \(speed): \(recorder.reading.text)")
            }
        }
    }

    @Test("Too slow an ornament is noticed, and one that holds up the tune", arguments: items)
    func slow(item: OrnamentItem) {
        #expect(!play(item, stretched(item, by: 4, holdsUp: true)).reading.isRight)
    }

    @Test("A leaning note that's crushed isn't one")
    func hurried() {
        #expect(!play(OrnamentItem(.leaning), stretched(OrnamentItem(.leaning), by: 0.2, holdsUp: false)).reading.isRight)
    }

    @Test("A trill can begin on either note and have any number, but not only a few")
    func trills() {
        func trill(_ keys: [Int], each: Double) -> OrnamentReading {
            var take = ConnectionTake()
            var at = 0.0
            for (key, step, length) in [(60, 0, 0.65), (65, 1, 0.65)] + keys.map({ ($0, 2, each) }) + [(62, 3, 0.65), (64, 4, 0.65), (60, 5, 1.3)] {
                take.notes.append(.init(key: key, step: step, on: at, off: at + length * 0.9))
                at += length
            }
            return play(OrnamentItem(.trill), take).reading
        }
        #expect(trill([64, 65, 64, 65, 64, 65, 64, 65, 64], each: 1.3 / 9).isRight)
        #expect(trill([65, 64, 65, 64, 65, 64, 65, 64, 65, 64, 65, 64], each: 1.3 / 12).isRight)
        #expect(!trill([65, 64, 65, 64], each: 1.3 / 4).isRight)
    }

    @Test("Another key is named, not counted as the note")
    func slips() {
        let item = OrnamentItem(.mordent)
        var recorder = OrnamentRecorder(item)
        func press(_ key: Int) -> OrnamentRecorder.Outcome { recorder.handle(NoteEvent(kind: .on, midiNote: UInt8(key), velocity: 80, source: .debug)) }
        #expect(press(67) == .right && press(65) == .right && press(64) == .right && press(65) == .wrong)
        #expect(recorder.position == OrnamentItem.place && recorder.nextKeys == [62])
        #expect(item.hint(Miss(notes: recorder.played, count: 1, position: 2)).contains("E D E"))
    }

    @Test("Settings survive kinds they don't know")
    func settings() throws {
        let read = try JSONDecoder().decode(OrnamentSettings.self, from: Data(#"{"kinds":["trill","glissando"]}"#.utf8))
        #expect(read.kinds == [.trill])
        #expect(try JSONDecoder().decode(OrnamentSettings.self, from: Data("{}".utf8)) == OrnamentSettings())
    }
}
