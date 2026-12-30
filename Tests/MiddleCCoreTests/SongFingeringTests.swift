import Foundation
import Testing
@testable import MiddleCCore

@Suite struct SongFingeringTests {
    /// Quarters on one staff; a chord is written `C4+E4`, a finger that's given `C4:2`.
    private func score(_ text: String, clef: Clef = .treble) -> Score {
        let events = text.split(separator: " ").enumerated().map { index, chord in
            Score.Event(staff: 0, start: index * 12, symbol: chord == "r" ? RhythmSymbol(.quarter, rest: true) : RhythmSymbol(.quarter),
                        notes: chord == "r" ? [] : chord.split(separator: "+").map { note in
                            let parts = note.split(separator: ":")
                            return Score.Note(SpelledPitch(String(parts[0]))!, finger: parts.count > 1 ? Int(parts[1]) : nil)
                        })
        }
        let bars = (events.count + 3) / 4
        return Score(clefs: [clef], key: .none, beatsPerBar: 4, beatUnit: 4, barLines: (0...bars).map { $0 * 48 }, events: events)
    }

    private func fingers(_ text: String, clef: Clef = .treble, shown: Bool = false) -> [[Int]] {
        let score = score(text, clef: clef), fingering = SongFingering(score)
        return score.events.indices.filter { !score.events[$0].isRest }.map { event in
            score.events[event].notes.indices.map { (shown ? fingering.shown : fingering.fingers)[SongPassage.NoteRef(event: event, note: $0)] ?? 0 }
        }
    }

    private func line(_ text: String, clef: Clef = .treble) -> [Int] { fingers(text, clef: clef).map { $0[0] } }

    @Test func fiveKeysAFingerEach() {
        #expect(line("C4 D4 E4 F4 G4 F4 E4 D4 C4") == [1, 2, 3, 4, 5, 4, 3, 2, 1])
        #expect(line("C3 D3 E3 F3 G3 F3 E3 D3 C3", clef: .bass) == [5, 4, 3, 2, 1, 2, 3, 4, 5])
    }

    @Test func scalesCrossWhereTheyUsuallyDo() {
        #expect(line("C4 D4 E4 F4 G4 A4 B4 C5") == [1, 2, 3, 1, 2, 3, 4, 5])
        #expect(line("C5 B4 A4 G4 F4 E4 D4 C4") == [5, 4, 3, 2, 1, 3, 2, 1])
        #expect(line("C3 D3 E3 F3 G3 A3 B3 C4", clef: .bass) == [5, 4, 3, 2, 1, 3, 2, 1])
        // The thumb stays off the black keys.
        for tonic in Scale.majorTonics {
            for isLeft in [false, true] {
                let item = ScaleRunItem(scale: Scale(tonic: tonic, type: .major), hands: isLeft ? .left : .right, octaves: 2)
                let row = line(item.pitches.map(\.id).joined(separator: " "), clef: item.clef)
                for (pitch, finger) in zip(item.pitches, row) where finger == 1 {
                    #expect(![1, 3, 6, 8, 10].contains(pitch.midiNumber % 12), "\(tonic) \(isLeft)")
                }
            }
        }
    }

    @Test func thePlainWayIsLeftAlone() {
        // No change of finger on a repeated key, just to reach a little less later.
        let twinkle = line("C4 C4 G4 G4 A4 A4 G4 r F4 F4 E4 E4 D4 D4 C4")
        #expect([0, 2, 4, 7, 9, 11].allSatisfy { twinkle[$0] == twinkle[$0 + 1] }, "\(twinkle)")
        // No hopping with one finger when the hand can be opened, or crossed.
        let row = line("E2 E3 G#3 r A2 E3 A3", clef: .bass)
        #expect(zip(row, row.dropFirst()).allSatisfy { $0 != $1 }, "\(row)")
    }

    @Test func chords() {
        #expect(fingers("C4+E4+G4") == [[1, 3, 5]] && fingers("E4+G4+C5") == [[1, 2, 5]] && fingers("C4+C5") == [[1, 5]])
        #expect(fingers("C3+E3+G3", clef: .bass) == [[5, 3, 1]])
        // Six keys can't be done with five fingers, but nothing falls over.
        #expect(fingers("C4+D4+E4+F4+G4+A4")[0].allSatisfy { (1...5).contains($0) })
    }

    @Test func whatIsWrittenStays() {
        #expect(line("C4:2 D4 E4 F4")[0] == 2)
        #expect(fingers("C4+E4:2+G4") == [[1, 2, 5]] || fingers("C4+E4:2+G4") == [[1, 2, 4]])
        // Two keys can't have the same one: then it's only a suggestion.
        #expect(Set(fingers("C4:3+E4:3")[0]).count == 2)
    }

    @Test func onlyWhatIsNewIsShown() {
        #expect(fingers("C4 D4 E4 F4 G4", shown: true) == [[1], [0], [0], [0], [0]])
        #expect(fingers("C4 D4 E4 F4 G4 A4 B4 C5", shown: true)[3] == [1])
        #expect(fingers("C4+E4+G4 C4+E4+G4", shown: true) == [[1, 3, 5], [0, 0, 0]])
    }

    @Test func readFromAFile() throws {
        let xml = """
            <score-partwise version="4.0"><part-list><score-part id="P1"><part-name>P</part-name></score-part></part-list><part id="P1"><measure number="1">
            <attributes><divisions>1</divisions><time><beats>2</beats><beat-type>4</beat-type></time><clef><sign>G</sign><line>2</line></clef></attributes>
            <note><pitch><step>C</step><octave>4</octave></pitch><duration>1</duration><type>quarter</type><notations><technical><fingering>3</fingering><fingering substitution="yes">1</fingering></technical></notations></note>
            <note><pitch><step>D</step><octave>4</octave></pitch><duration>1</duration><type>quarter</type><notations><technical><fingering>9</fingering></technical></notations></note>
            </measure></part></score-partwise>
            """
        let score = try Song(data: Data(xml.utf8), name: "").score
        #expect(score.events.map { $0.notes[0].finger } == [3, nil])
        #expect(SongFingering(score).fingers[SongPassage.NoteRef(event: 0, note: 0)] == 3)
    }

    /// Every key of every song gets one, and no chord asks for the impossible.
    @Test(arguments: IncludedSong.all.indices)
    func everySong(_ index: Int) throws {
        let score = try IncludedSong.all[index].song().score, fingering = SongFingering(score)
        var thumbsOnBlack = 0, count = 0
        for (hands, isLeft) in [(SongHands.right, false), (.left, true)] {
            for moment in SongPassage(score, hands: hands).moments {
                let keys = zip(moment.keys, moment.notes).sorted { $0.0 < $1.0 }
                let row = try keys.map { try #require(fingering.fingers[$0.1[0]]) }
                count += row.count
                // In octaves and chords there's often no choice.
                if row.count == 1 { thumbsOnBlack += zip(keys, row).count { [1, 3, 6, 8, 10].contains($0.0 % 12) && $1 == 1 } }
                guard row.count <= 5 else { continue }
                #expect(zip(row, row.dropFirst()).allSatisfy { isLeft ? $0 > $1 : $0 < $1 }, "\(IncludedSong.all[index].title)")
            }
        }
        #expect(Set(fingering.shown.keys).isSubset(of: fingering.fingers.keys))
        // Where nearly every chord is a new place for the hand, they all show.
        #expect(fingering.shown.count < count || IncludedSong.all[index].id == "included:prelude-c-minor")
        #expect(Double(thumbsOnBlack) < 0.12 * Double(count), "\(IncludedSong.all[index].title): \(thumbsOnBlack) of \(count)")
    }
}
